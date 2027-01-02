// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class LPt extends L {
  LPt([String locale = 'pt']) : super(locale);

  @override
  String get drawSpace => 'Espaço';

  @override
  String get barToolSpace =>
      'Arraste para baixo ou para o lado para abrir espaço. Arraste de volta para tirá-lo.';

  @override
  String atomNewerVersion(String version) {
    return 'Criado no Openote $version';
  }

  @override
  String get atomNewerVersionUnknown =>
      'Criado numa versão mais recente do Openote';

  @override
  String get atomUpdateToView => 'Atualize o Openote para o ver';

  @override
  String get barBackToEquation => 'Voltar às ferramentas de equação';

  @override
  String barBadgeCount(int count) {
    return '$count';
  }

  @override
  String barBold(String keys) {
    return 'Negrito ($keys)';
  }

  @override
  String get barBulletList => 'Lista com marcadores';

  @override
  String get barCheckbox => 'Caixa de seleção';

  @override
  String get barClickIntoTextBox => 'Clique primeiro numa caixa de texto';

  @override
  String get barDueDateChange => 'Mudar a data de vencimento';

  @override
  String get barDueDateClear => 'Tirar a data de vencimento';

  @override
  String get barDueDatePickerConfirm => 'Definir';

  @override
  String get barDueDatePickerTitle => 'Data de vencimento';

  @override
  String get barDueDateSet => 'Data de vencimento';

  @override
  String get barEquationBadge => 'Equação';

  @override
  String get barEraserSplit => 'Apaga só onde você esfrega';

  @override
  String get barEraserWhole => 'Apaga traços inteiros';

  @override
  String get barEscWhenDone => 'Pressione Esc quando terminar';

  @override
  String get barExport => 'Exportar';

  @override
  String get barExportCanvas => 'Obsidian Canvas (.canvas)';

  @override
  String get barExportInk => 'Só o desenho (.inkml)';

  @override
  String get barExportPdfPicture => 'PDF (como imagem)';

  @override
  String get barExportPrint => 'Imprimir';

  @override
  String get barFindOnPage => 'Procurar na página';

  @override
  String barFindOnPageTip(String keys) {
    return 'Procurar na página ($keys)';
  }

  @override
  String get barFontSizeDefault => 'Padrão';

  @override
  String barFontSizePt(String size) {
    return '$size pt';
  }

  @override
  String get barHeading1 => 'Título 1';

  @override
  String get barHighlight => 'Destaque';

  @override
  String get barInkColourTitle => 'Cor da caneta';

  @override
  String get barInkHighlighterColourTitle => 'Cor do marcador';

  @override
  String get barInkMoreColours => 'Mais cores';

  @override
  String get barInkPickColour => 'Obter uma cor da página';

  @override
  String get barInkPickingHint => 'Clique na página para pegar a cor.';

  @override
  String get barInlineCode => 'Código no texto';

  @override
  String barItalic(String keys) {
    return 'Itálico ($keys)';
  }

  @override
  String get barLassoHint => 'Contorne um desenho para selecioná-lo';

  @override
  String get barNumberedList => 'Lista numerada';

  @override
  String get barPageOverview => 'Vista geral da página';

  @override
  String get barPlanner => 'Agenda';

  @override
  String barPlannerOverdue(int count) {
    return 'Agenda: $count para hoje ou atrasados';
  }

  @override
  String barPlannerToday(int count) {
    return 'Agenda: $count para hoje';
  }

  @override
  String get barQuote => 'Citação';

  @override
  String barRedo(String keys) {
    return 'Refazer ($keys)';
  }

  @override
  String barRemindersWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lembretes',
      one: '1 lembrete',
    );
    return '$_temp0 esperando';
  }

  @override
  String barSaveFailed(String reason) {
    return 'Não foi possível salvar o arquivo. $reason';
  }

  @override
  String get barSettings => 'Configurações';

  @override
  String get barStrikethrough => 'Tachado';

  @override
  String get barStudy => 'Recapitular';

  @override
  String barStudyDue(int due, int total, String countdown) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total cartões',
      one: '1 cartão',
    );
    return '$due de $_temp0 para revisar nesta seção$countdown';
  }

  @override
  String get barStudyEmpty =>
      'Marque uma linha como Pergunta ou Definição para criar cartões';

  @override
  String barStudyDeadlineCountdown(String when) {
    return ' · prazo $when';
  }

  @override
  String get barTabDraw => 'Desenhar';

  @override
  String get barTabHome => 'Início';

  @override
  String get barTabInsert => 'Inserir';

  @override
  String get barTabPage => 'Página';

  @override
  String get barTagLine => 'Marcar esta linha';

  @override
  String barTagged(String tags) {
    return 'Marcada: $tags';
  }

  @override
  String get barTextColour => 'Cor do texto';

  @override
  String get barTextFont => 'Fonte';

  @override
  String get barTextSize => 'Tamanho do texto';

  @override
  String get barToolEraser => 'Borracha (E)';

  @override
  String get barToolHighlighter => 'Marca-texto (H)';

  @override
  String get barToolLasso => 'Laço';

  @override
  String get barToolPen => 'Caneta (P)';

  @override
  String get barToolSelect => 'Selecionar (V)';

  @override
  String get barToolText => 'Texto (T)';

  @override
  String barUnderline(String keys) {
    return 'Sublinhado ($keys)';
  }

  @override
  String barUndo(String keys) {
    return 'Desfazer ($keys)';
  }

  @override
  String canvasDeleteSelection(String keys) {
    return 'Apagar ($keys)';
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
  String get commandNotInDemo => 'Não disponível na demonstração web';

  @override
  String get commonBack => 'Voltar';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonClose => 'Fechar';

  @override
  String get commonCopy => 'Copiar';

  @override
  String get commonDetailsAdvanced => 'Detalhes (avançado)';

  @override
  String get commonDone => 'Pronto';

  @override
  String get commonNext => 'Avançar';

  @override
  String get commonOff => 'Não';

  @override
  String get commonOn => 'Sim';

  @override
  String get commonOpen => 'Abrir';

  @override
  String get commonSkip => 'Pular';

  @override
  String importBringingIn(String name, int done, int total) {
    return 'Importando “$name”: $done de $total páginas…';
  }

  @override
  String get importCancelledLabel => 'Importação cancelada.';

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
      other: '$count páginas importadas. Não importado: $detail.',
      one: '1 página importada. Não importado: $detail.',
    );
    return '$_temp0';
  }

  @override
  String get importEmptyNotebook => 'Esse caderno não tem páginas.';

  @override
  String get importFailedGeneric => 'Não foi possível importar esse caderno.';

  @override
  String importFoundPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas para importar. Começando…',
      one: '1 página para importar. Começando…',
    );
    return '$_temp0';
  }

  @override
  String importFoundSections(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seções encontradas. Verificando…',
      one: '1 seção encontrada. Verificando…',
    );
    return '$_temp0';
  }

  @override
  String get importLookingAround => 'Verificando o caderno…';

  @override
  String importPartialBroke(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Algo deu errado. $count páginas já estão aqui, e o Openote termina o resto depois.',
      one:
          'Algo deu errado. 1 página já está aqui, e o Openote termina o resto depois.',
    );
    return '$_temp0';
  }

  @override
  String importPartialThrottled(String detail, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$detail $count páginas já estão aqui. O Openote termina o resto depois.',
      one: '$detail 1 página já está aqui. O Openote termina o resto depois.',
    );
    return '$_temp0';
  }

  @override
  String get importReading => 'Lendo o caderno…';

  @override
  String get importSigningIn => 'Entrando no OneNote…';

  @override
  String importStoppedKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Parado. $count páginas foram importadas. Você pode terminar depois.',
      one: 'Parado. 1 página foi importada. Você pode terminar depois.',
    );
    return '$_temp0';
  }

  @override
  String get importStopping => 'Parando…';

  @override
  String importThrottled(int seconds) {
    return 'A Microsoft pediu ao Openote para ir mais devagar. Continuando em $seconds s.';
  }

  @override
  String get importThrottledSoon =>
      'A Microsoft pediu ao Openote para ir mais devagar. Continuando em breve.';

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
    return 'Importando “$name”…';
  }

  @override
  String get insertBoard => 'Quadro';

  @override
  String get insertBoardTip => 'Colunas de cartões que você vai movendo';

  @override
  String get insertCode => 'Código';

  @override
  String get insertEquation => 'Equação';

  @override
  String get insertFile => 'Arquivo';

  @override
  String get insertFlashcardItem => 'Cartão';

  @override
  String get insertGroupImport => 'Importar';

  @override
  String get insertGroupLinkUp => 'Links';

  @override
  String get insertGroupWrite => 'Escrever';

  @override
  String get insertLinkToPage => 'Link para uma página';

  @override
  String get insertPageLink => 'Link';

  @override
  String get insertPageWindow => 'Janela';

  @override
  String get insertPdfAsCard => 'Em um visualizador pop-up';

  @override
  String get insertPdfAsCardTip =>
      'Coloca um pequeno botão na página. Clique nele para ler o PDF no visualizador do próprio Openote, sobre suas notas.';

  @override
  String get insertPdfFailed => 'Não foi possível importar o PDF.';

  @override
  String insertPdfImported(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas importadas',
      one: '1 página importada',
    );
    return '$_temp0$where. Escreva nelas com a caneta e pesquise o texto.';
  }

  @override
  String get insertPdfOntoThisPage => ' nesta página';

  @override
  String get insertPdfPerPage => 'Cada uma em sua própria página';

  @override
  String get insertPdfPrintout => 'Impresso nesta página';

  @override
  String get insertPdfSlides => 'PDF';

  @override
  String get insertPdfUnreadable => 'Não foi possível ler o PDF.';

  @override
  String get insertPickImages => 'Imagens';

  @override
  String get insertPickTables => 'Tabelas';

  @override
  String get insertPickVideo => 'Vídeo e áudio';

  @override
  String get insertPicture => 'Imagem';

  @override
  String get insertTable => 'Tabela';

  @override
  String get insertTableFromFile => 'De um arquivo';

  @override
  String get insertTableFromFileTip => 'CSV ou Excel';

  @override
  String get insertVideo => 'Vídeo';

  @override
  String get insertVideoTip => 'Uma gravação, ou qualquer link da web';

  @override
  String mathSemanticLabel(String latex) {
    return 'Equação: $latex';
  }

  @override
  String get navBinEmpty => 'Nada apagado.';

  @override
  String navBinRetention(int days) {
    return 'Os itens são apagados de vez depois de $days dias.';
  }

  @override
  String get navColour => 'Cor';

  @override
  String get navComingUp => 'Em breve';

  @override
  String navDeleteForeverTitle(String title) {
    return 'Apagar “$title” de vez?';
  }

  @override
  String get navDeletePermanently => 'Apagar de vez';

  @override
  String get navSectionsHeader => 'Seções';

  @override
  String get navNewSectionOrGroup => 'Nova seção ou grupo';

  @override
  String get dropMoveAbove => 'Mover para cima';

  @override
  String get dropMoveBelow => 'Mover para baixo';

  @override
  String get dropGroupTogether => 'Agrupar';

  @override
  String get dropMoveIntoGroup => 'Mover para o grupo';

  @override
  String get dropMoveToSection => 'Mover para a seção';

  @override
  String get navBinEmptyAction => 'Esvaziar';

  @override
  String get navBinEmptyTitle => 'Esvaziar a lixeira?';

  @override
  String get navBinEmptyBody =>
      'Tudo o que está nela é apagado de vez. Não é possível desfazer.';

  @override
  String get navBinEmptySharedNote =>
      'Os cadernos de uma pasta na nuvem são removidos apenas deste dispositivo.';

  @override
  String get navBinDeleteOneBody => 'Não é possível desfazer.';

  @override
  String get navBinKeepsCloudCopy =>
      'Ele está numa pasta na nuvem, então os seus outros dispositivos mantêm a cópia deles.';

  @override
  String get navBinDeleteNotebookBody =>
      'Todas as páginas dele também são apagadas. Não é possível desfazer.';

  @override
  String get navBinKindPage => 'Página';

  @override
  String get navBinKindSection => 'Seção';

  @override
  String get navBinKindGroup => 'Grupo';

  @override
  String get navBinKindNotebook => 'Caderno';

  @override
  String navBinItemLine(String kind, String when) {
    return '$kind · $when';
  }

  @override
  String get reviewTitle => 'Revisar';

  @override
  String reviewChip(int count) {
    return '$count para revisar';
  }

  @override
  String get reviewChecking => 'Verificando…';

  @override
  String fixNoticeRevert(String word) {
    return 'Voltar para “$word”';
  }

  @override
  String reviewSubtitle(int count, String language) {
    return 'Nesta página · $count para revisar · $language';
  }

  @override
  String get reviewSpelling => 'Ortografia';

  @override
  String get reviewGrammar => 'Gramática';

  @override
  String get reviewPunctuation => 'Pontuação';

  @override
  String get reviewFixAll => 'Corrigir tudo';

  @override
  String get reviewAccept => 'Aceitar';

  @override
  String get reviewIgnore => 'Ignorar';

  @override
  String get reviewAddToDictionary => 'Adicionar ao dicionário';

  @override
  String get reviewNotInDictionary => 'Não está no dicionário';

  @override
  String get reviewRemove => 'Remover';

  @override
  String get reviewAllClear => 'Nada para revisar.';

  @override
  String reviewFixedSpelling(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erros de ortografia corrigidos.',
      one: '1 erro de ortografia corrigido.',
    );
    return '$_temp0';
  }

  @override
  String reviewFixedGrammar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erros gramaticais corrigidos.',
      one: '1 erro gramatical corrigido.',
    );
    return '$_temp0';
  }

  @override
  String reviewFixedPunctuation(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erros de pontuação corrigidos.',
      one: '1 erro de pontuação corrigido.',
    );
    return '$_temp0';
  }

  @override
  String get navHideSections => 'Ocultar seções';

  @override
  String get navRecent => 'Recentes';

  @override
  String get navFavourites => 'Favoritos';

  @override
  String get navHomeEmpty =>
      'As páginas que você abre aparecem aqui. Adicione uma página aos favoritos pelo menu dela.';

  @override
  String get navRecentTip => 'Páginas recentes e favoritas';

  @override
  String get navLinkCopied => 'Link copiado.';

  @override
  String navLockedCannotDelete(String title) {
    return '“$title” está bloqueada. Tire a senha primeiro.';
  }

  @override
  String get navMenuAddFavourite => 'Adicionar aos favoritos';

  @override
  String get navMenuCopyLink => 'Copiar link';

  @override
  String get navMenuDuplicate => 'Duplicar';

  @override
  String get navMenuMakeSubpage => 'Tornar subpágina';

  @override
  String get navMenuMoveBackOut => 'Subir um nível';

  @override
  String get navMenuMoveDown => 'Mover para baixo';

  @override
  String get navMenuMoveToGroup => 'Mover para um grupo';

  @override
  String get navMenuMoveUp => 'Mover para cima';

  @override
  String get navMenuNewPage => 'Nova página';

  @override
  String get navMenuPrint => 'Imprimir';

  @override
  String get navMenuPrintSection => 'Imprimir a seção';

  @override
  String get navMenuRemoveDeadline => 'Tirar o prazo';

  @override
  String get navMenuRemoveFavourite => 'Tirar dos favoritos';

  @override
  String get navMenuRemovePasscode => 'Tirar a senha';

  @override
  String get navMenuRename => 'Renomear';

  @override
  String get navMenuSetDeadline => 'Definir o prazo';

  @override
  String get navMenuSortAZ => 'Ordenar por nome';

  @override
  String get navMenuSortEdited => 'Ordenar pela última edição';

  @override
  String navNewPageIn(String section) {
    return 'Nova página em $section';
  }

  @override
  String get navNewSection => 'Nova seção';

  @override
  String get navNewSectionGroup => 'Novo grupo';

  @override
  String get navNoGroupTopLevel => 'Sem grupo';

  @override
  String navNoMatches(String query) {
    return 'Nada encontrado para “$query”';
  }

  @override
  String get navNoPages => 'Ainda não há páginas';

  @override
  String get navNoSections => 'Ainda não há seções';

  @override
  String get navOpen => 'Abrir';

  @override
  String get navSeeAll => 'Ver tudo';

  @override
  String navPasscodeRemoved(String title) {
    return 'Senha removida de “$title”.';
  }

  @override
  String get navRecycleBin => 'Lixeira';

  @override
  String get navRestore => 'Restaurar';

  @override
  String get navSearchHint => 'Procurar';

  @override
  String get navShowSections => 'Mostrar seções';

  @override
  String get navUndo => 'Desfazer';

  @override
  String navMovedToBin(String title) {
    return '“$title” foi para a lixeira.';
  }

  @override
  String get navUntitled => 'Sem título';

  @override
  String get defaultNotebookName => 'Meu caderno';

  @override
  String defaultSectionName(int number) {
    return 'Seção $number';
  }

  @override
  String defaultGroupName(int number) {
    return 'Grupo $number';
  }

  @override
  String get defaultPageName => 'Página sem título';

  @override
  String defaultCopyName(String name) {
    return '$name (cópia)';
  }

  @override
  String nbCheckingPageProgress(int done, int total) {
    return 'Conferindo a página $done de $total…';
  }

  @override
  String get nbCheckingPages => 'Conferindo as páginas…';

  @override
  String get nbRemoveFromComputer => 'Remover deste dispositivo';

  @override
  String get nbDeleteEverywhere => 'Apagar em todos os lugares';

  @override
  String nbDeleteEverywhereTitle(String title) {
    return 'Apagar “$title” em todos os lugares?';
  }

  @override
  String get nbDeleteEverywhereBody =>
      'Ele é apagado da pasta na nuvem e de todos os dispositivos que a usam. Não dá para desfazer.';

  @override
  String nbRemoveSharedTitle(String title) {
    return 'Remover “$title” deste dispositivo?';
  }

  @override
  String get nbCreate => 'Criar';

  @override
  String get nbDuplicate => 'Duplicar';

  @override
  String nbDuplicateGroup(int copies, String title, String size) {
    return '“$title” · $copies cópias · $size a liberar';
  }

  @override
  String get nbDuplicates => 'Possíveis duplicados';

  @override
  String get nbDuplicatesHint =>
      'Eles têm o mesmo nome e número de páginas. Fique com o maior, porque um menor pode ser uma importação incompleta.';

  @override
  String get nbImportBusy =>
      'Já há uma importação em andamento — uma de cada vez.';

  @override
  String get nbImportGit => 'Endereço git';

  @override
  String get nbImportMarkdown => 'Pasta de Markdown';

  @override
  String get nbImportStarted =>
      'Importando em segundo plano. Você pode continuar; o cartão no canto avisa quando terminar.';

  @override
  String nbImportedFromOneNote(String what, String strokeNote) {
    return 'Importado $what do OneNote.$strokeNote';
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
  String get nbMoveToBin => 'Mover para a lixeira';

  @override
  String get nbNameHint => 'Nome do caderno';

  @override
  String get nbNewTitle => 'Novo caderno';

  @override
  String get nbNoMarkdown => 'Nenhum arquivo Markdown encontrado nessa pasta.';

  @override
  String get nbNothingToRepair => 'Nada para reparar.';

  @override
  String get nbOneFileEmpty => 'Não deu para ler nada desse arquivo .one.';

  @override
  String get nbOnePkgFileType => 'Pacote de caderno do OneNote';

  @override
  String nbReadFileFailed(String reason) {
    return 'Não deu para ler esse arquivo: $reason';
  }

  @override
  String nbReadFolderFailed(String reason) {
    return 'Não deu para importar essa pasta: $reason';
  }

  @override
  String get nbReadingFolder => 'Lendo a pasta…';

  @override
  String get nbRename => 'Renomear';

  @override
  String nbRepairFailed(String reason) {
    return 'O reparo falhou: $reason';
  }

  @override
  String nbRepaired(String boxes, String pages) {
    return 'Reparadas $boxes em $pages.';
  }

  @override
  String nbRepairedBoxes(int blocks) {
    String _temp0 = intl.Intl.pluralLogic(
      blocks,
      locale: localeName,
      other: '$blocks caixas',
      one: '1 caixa',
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
  String get nbTitle => 'Cadernos';

  @override
  String get objectRowCharacters => 'Caracteres';

  @override
  String get objectRowCharactersNoSpaces => 'Sem espaços';

  @override
  String get objectRowLandscape => 'Paisagem';

  @override
  String objectRowMinutes(int n) {
    return '$n min';
  }

  @override
  String get objectRowPaperSize => 'Tamanho do papel';

  @override
  String get objectRowReadingTime => 'Tempo de leitura';

  @override
  String get objectRowSnapOff => 'Alinhar à grade: não';

  @override
  String get objectRowSnapOn => 'Alinhar à grade: sim';

  @override
  String get objectRowWordCount => 'Contagem de palavras';

  @override
  String objectRowWordTally(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted palavras',
      one: '1 palavra',
      zero: 'nenhuma palavra',
    );
    return '$_temp0';
  }

  @override
  String get objectRowWords => 'Palavras';

  @override
  String get objectRowZoomFit => 'Ajustar à tela';

  @override
  String objectRowZoomIn(String keys) {
    return 'Aproximar ($keys)';
  }

  @override
  String objectRowZoomOut(String keys) {
    return 'Afastar ($keys)';
  }

  @override
  String objectRowZoomPercent(int percent) {
    return '$percent%';
  }

  @override
  String objectRowZoomReset(String keys) {
    return 'Redefinir o zoom ($keys)';
  }

  @override
  String get onboardingCloudAction => 'Entrar';

  @override
  String get onboardingCloudBody =>
      'Escolha um arquivo exportado ou entre na Microsoft.';

  @override
  String get onboardingCloudTitle => 'Importar do OneNote';

  @override
  String get onboardingFreshAction => 'Criar';

  @override
  String get onboardingFreshBody =>
      'Um caderno vazio. Você pode importar notas depois.';

  @override
  String get onboardingFreshTitle => 'Novo caderno';

  @override
  String get onboardingImportDone => 'Seu caderno está pronto';

  @override
  String get onboardingImportRunning =>
      'Pode continuar. O cartão no canto mostra quando terminar.';

  @override
  String onboardingImportingFile(String fileName) {
    return 'Importando $fileName';
  }

  @override
  String get onboardingNoNativeCore =>
      'Esta cópia do Openote não pode importar arquivos do OneNote.';

  @override
  String get onboardingOneNoteAction => 'Escolher arquivo';

  @override
  String get onboardingOnePkgFileType => 'Pacote de caderno do OneNote';

  @override
  String get onboardingOpenFailed => 'Não foi possível abrir esse caderno.';

  @override
  String get onboardingReadFailed => 'Não foi possível ler esse arquivo.';

  @override
  String get onboardingStartWriting => 'Começar a escrever';

  @override
  String get onboardingStep1Body =>
      'Clique em qualquer lugar e digite. Mova uma caixa pela barra de cima e arraste imagens para dentro.';

  @override
  String get onboardingStep1Title => 'Escreva em qualquer lugar';

  @override
  String onboardingStep2Body(String keys) {
    return 'Pressione $keys para uma equação, e 1/2 vira uma fração. Desenhe com caneta, dedo ou mouse na aba Desenhar.';
  }

  @override
  String get onboardingStep2Title => 'Matemática e desenho';

  @override
  String get onboardingStep3Body =>
      'Cada caderno é uma pasta num formato aberto, sem precisar de conta. Coloque-o numa pasta na nuvem para usá-lo nos seus outros dispositivos.';

  @override
  String get onboardingStep3Title => 'As suas notas são suas';

  @override
  String get onboardingSyncAction => 'Configurar';

  @override
  String get onboardingSyncBodyAlso =>
      'Nenhum desses? Escolha você mesmo a pasta.';

  @override
  String get onboardingSyncBodyFirst =>
      'Google Drive, OneDrive, iCloud, Dropbox, Syncthing ou GitHub.';

  @override
  String get onboardingSyncTitle => 'Sincronizar com outro aparelho';

  @override
  String get oneNoteCloudContinue => 'Continuar com a Microsoft';

  @override
  String get oneNoteCloudEmpty => 'Nenhum caderno nesta conta.';

  @override
  String get oneNoteCloudLoading => 'Procurando seus cadernos…';

  @override
  String get oneNoteCloudOther => 'Usar outra conta';

  @override
  String get oneNoteCloudSignIn => 'Entrar na Microsoft';

  @override
  String get oneNoteCloudSigningIn => 'Aguardando seu navegador…';

  @override
  String get oneNoteCloudTitle => 'Importar do OneNote';

  @override
  String get oneNoteFileBody =>
      'Sem precisar entrar. Primeiro exporte um caderno ou uma seção do OneNote no Windows.';

  @override
  String get oneNoteFileTitle => 'Usar um arquivo exportado';

  @override
  String get oneNotePickTitle => 'Quais cadernos?';

  @override
  String get oneNoteSignInBody => 'Funciona com uma conta Microsoft pessoal.';

  @override
  String get penButtonEraser => 'Borracha';

  @override
  String get penButtonLasso => 'Laço';

  @override
  String get penButtonNothing => 'Nada';

  @override
  String get penButtonSelect => 'Selecionar';

  @override
  String get settingsAbout => 'Sobre';

  @override
  String get settingsAi => 'Acesso da IA';

  @override
  String get settingsAiOff =>
      'Desativado. Conecte o Claude ou outro assistente de IA.';

  @override
  String get settingsAiOn =>
      'Ativado. Assistentes de IA neste dispositivo podem ler suas notas.';

  @override
  String get settingsAppearance => 'Aparência';

  @override
  String get settingsCheckUpdates => 'Procurar atualizações';

  @override
  String get settingsConnections => 'Conexões';

  @override
  String get settingsDiagnostics => 'Diagnóstico';

  @override
  String get settingsHelp => 'Ajuda';

  @override
  String get settingsUiScale => 'Tamanho da interface';

  @override
  String get settingsUiScaleHint => 'Torna a janela inteira maior ou menor.';

  @override
  String settingsUiScaleLimited(String size) {
    return 'Mostrando $size: esta janela é pequena demais para mais.';
  }

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get settingsLanguageAuto => 'Padrão do sistema';

  @override
  String get settingsLanguageContribute =>
      'Como adicionar ou corrigir um idioma';

  @override
  String get settingsPenAndTouch => 'Caneta e toque';

  @override
  String get settingsPenButton => 'O botão lateral da caneta';

  @override
  String get settingsPenButtonHint =>
      'A ferramenta que você usa enquanto o segura.';

  @override
  String get settingsHoldToErase => 'Segurar a caneta parada para apagar';

  @override
  String get settingsHoldToEraseHint => 'Apaga até você levantar a caneta.';

  @override
  String get settingsScribbleToErase => 'Rabiscar para apagar';

  @override
  String get settingsScribbleToEraseHint =>
      'Rabisque sobre a escrita para apagá-la.';

  @override
  String get settingsPenTest => 'Teste de caneta e toque';

  @override
  String get settingsPenTestHint => 'O que a caneta e seus botões informam.';

  @override
  String get settingsShortcuts => 'Atalhos de teclado';

  @override
  String get settingsReportProblem =>
      'Relatar um problema ou sugerir uma ideia';

  @override
  String get settingsReportProblemHint =>
      'Abre o GitHub. É preciso uma conta gratuita do GitHub.';

  @override
  String get settingsContact => 'Contacto';

  @override
  String get settingsContactHint =>
      'Escreva para info@openote.org. Abre a sua aplicação de correio.';

  @override
  String get settingsSpellCheck => 'Corretor ortográfico';

  @override
  String get appearanceNightInk => 'Tinta noturna';

  @override
  String get appearanceMidnight => 'Meia-noite';

  @override
  String get appearanceHighContrast => 'Alto contraste';

  @override
  String get settingsMatchComputer => 'Acompanhar o meu dispositivo';

  @override
  String get settingsMatchComputerHint =>
      'Claro ou escuro, como seu dispositivo.';

  @override
  String get settingsWhenLight => 'Quando o meu dispositivo é claro';

  @override
  String get settingsWhenDark => 'Quando o meu dispositivo é escuro';

  @override
  String get settingsThemeGallery => 'Temas';

  @override
  String settingsThemeFollowingLight(String name) {
    return 'Seu dispositivo está no modo claro agora, então o Openote mostra $name.';
  }

  @override
  String settingsThemeFollowingDark(String name) {
    return 'Seu dispositivo está no modo escuro agora, então o Openote mostra $name.';
  }

  @override
  String get settingsFestive => 'Decorações sazonais';

  @override
  String get settingsThemeDark => 'Escuro';

  @override
  String get settingsThemeLight => 'Claro';

  @override
  String get settingsTitle => 'Configurações';

  @override
  String get settingsTouchDrawing => 'Desenhar com o dedo';

  @override
  String get settingsTouchDrawingHint => 'Dois dedos sempre movem e ampliam.';

  @override
  String settingsUpToDate(String version) {
    return 'Você está atualizado ($version).';
  }

  @override
  String settingsVersion(String version) {
    return 'Openote $version';
  }

  @override
  String get settingsWelcomeTour => 'Tour de boas-vindas';

  @override
  String get settingsWelcomeTourHint => 'Um breve tour pelo Openote.';

  @override
  String get settingsWhatsNew => 'Novidades';

  @override
  String get settingsWriting => 'Escrita e desenho';

  @override
  String get shellAlreadyUpToDate => 'Em dia.';

  @override
  String shellCloseEsc(String keys) {
    return 'Fechar ($keys)';
  }

  @override
  String get shellCreateFirstPage => 'Nova página';

  @override
  String get shellDemoNothingSaved => 'Demonstração. Nada é salvo.';

  @override
  String get shellEmptyBody =>
      'Tudo o que você faz aqui fica no seu dispositivo,\nnum formato aberto que é seu.';

  @override
  String get shellEmptyTitle => 'Ainda não há páginas';

  @override
  String get shellHeadingsHint =>
      'Comece uma linha com # para criar um título.';

  @override
  String get shellLinkedFrom => 'Páginas que apontam para cá';

  @override
  String get shellLinksTo => 'Aponta para';

  @override
  String shellNextMatch(String keys) {
    return 'Próximo resultado ($keys)';
  }

  @override
  String get shellNoBacklinks => 'Nenhuma página aponta para cá ainda.';

  @override
  String get shellNoHeadings => 'Não há títulos nesta página.';

  @override
  String get shellNoLinks => 'Esta página ainda não aponta para nada.';

  @override
  String get shellNoMatches => 'Nada encontrado';

  @override
  String get shellNoTags => 'Ainda não há marcadores neste caderno.';

  @override
  String get shellNothingReplaced => 'Nada foi substituído.';

  @override
  String shellPreviousMatch(String keys) {
    return 'Resultado anterior ($keys)';
  }

  @override
  String shellPulled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count alterações recebidas.',
      one: '1 alteração recebida.',
    );
    return '$_temp0';
  }

  @override
  String get shellReplace => 'Substituir';

  @override
  String get shellReplaceAll => 'Substituir tudo';

  @override
  String get shellReplaceWith => 'Substituir por';

  @override
  String shellReplaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count correspondências substituídas.',
      one: '1 correspondência substituída.',
    );
    return '$_temp0';
  }

  @override
  String get shellChangesSaved => 'Alterações salvas';

  @override
  String get shellSaving => 'Salvando…';

  @override
  String shellTagGroup(String tag, int count) {
    return '$tag  ($count)';
  }

  @override
  String get shellTagsHint =>
      'Marque uma linha para encontrá-la de novo, estudá-la ou dar a ela uma data de vencimento.';

  @override
  String get shellUnlock => 'Desbloquear';

  @override
  String get tableColumnLeft => 'Inserir coluna à esquerda';

  @override
  String get tableColumnRight => 'Inserir coluna à direita';

  @override
  String get tableDeleteColumn => 'Apagar coluna';

  @override
  String get tableDeleteRow => 'Apagar linha';

  @override
  String get tableRowAbove => 'Inserir linha acima';

  @override
  String get tableRowBelow => 'Inserir linha abaixo';

  @override
  String get tagContact => 'Contato';

  @override
  String get tagCritical => 'Urgente';

  @override
  String get tagCustom => 'Marcador';

  @override
  String get tagDefinition => 'Definição';

  @override
  String get tagIdea => 'Ideia';

  @override
  String get tagImportant => 'Importante';

  @override
  String get tagQuestion => 'Pergunta';

  @override
  String get tagRemember => 'Lembrar';

  @override
  String get tagTodo => 'A fazer';

  @override
  String get touchDrawAlways => 'Sempre';

  @override
  String get touchDrawAuto => 'Automático';

  @override
  String get touchDrawNever => 'Nunca';

  @override
  String updateAvailable(String version) {
    return 'O Openote $version está disponível';
  }

  @override
  String updateYouHave(String version) {
    return 'Você tem a $version.';
  }

  @override
  String get updateDownloading => 'Baixando…';

  @override
  String updateDownloadingPercent(int percent) {
    return 'Baixando… $percent%';
  }

  @override
  String get updateWillRestart =>
      'Suas notas são salvas primeiro. Depois o Openote fecha, atualiza e abre de novo.';

  @override
  String get updateInstallYourself => 'Baixe e instale você mesmo.';

  @override
  String get updateNotNow => 'Agora não';

  @override
  String get updateNow => 'Atualizar agora';

  @override
  String get updateDownload => 'Baixar';

  @override
  String get settingsGrammarCheck => 'Verificar a gramática';

  @override
  String get settingsAutoCorrect => 'Corrigir pequenos erros de digitação';

  @override
  String get settingsAutoCapitalize => 'Maiúscula no início das frases';

  @override
  String get settingsSpellLanguage => 'Idioma da ortografia';

  @override
  String get settingsSpellLanguageSystem => 'Padrão do sistema';

  @override
  String get settingsSpellLanguageOther => 'Outro idioma (não verificado)';

  @override
  String get settingsEnglishAU => 'Inglês (Austrália)';

  @override
  String get settingsEnglishGB => 'Inglês (Reino Unido)';

  @override
  String get settingsEnglishUS => 'Inglês (Estados Unidos)';

  @override
  String get settingsEnglishCA => 'Inglês (Canadá)';

  @override
  String get settingsEnglishIN => 'Inglês (Índia)';

  @override
  String get settingsWritingEnglishOnly =>
      'Gramática, correção de erros de digitação e maiúsculas só funcionam em inglês.';

  @override
  String get barTabWrite => 'Escrever';

  @override
  String get insertNotYet => 'Ainda não';

  @override
  String get barHideKeyboard => 'Ocultar o teclado';

  @override
  String get pageSheetBlank => 'Em branco';

  @override
  String get pageSheetGrid => 'Grade';

  @override
  String get pageSheetDots => 'Pontos';

  @override
  String get pageSheetRuled => 'Pautada';

  @override
  String get pageSheetPaper => 'Papel';

  @override
  String get pageSheetCanvas => 'Tela';

  @override
  String get pageSheetSnap => 'Ajustar';

  @override
  String get pageSheetFit => 'Encaixar';

  @override
  String get navOpening => 'Abrindo caderno…';

  @override
  String get openFolderTitle => 'Abrir de uma pasta';

  @override
  String get openFolderBody =>
      'Escolha a pasta onde estão seus cadernos, como uma do Google Drive, OneDrive ou Dropbox.';

  @override
  String get openFolderChoose => 'Escolher pasta';

  @override
  String get openFolderNone =>
      'Não há cadernos ali. Escolha a pasta que os contém, ou a pasta de um caderno (que termina em .onotebook).';

  @override
  String get openFolderLooking => 'Procurando cadernos…';

  @override
  String get openFolderReading => 'Lendo as notas…';

  @override
  String get openFolderOpened =>
      'Aberto. As imagens carregam quando você chega nelas.';

  @override
  String get openFolderUnreadable =>
      'Não foi possível ler essa pasta. Escolha-a de novo e permita o acesso.';

  @override
  String get openFolderNotNotebook =>
      'Essa pasta não é um caderno. Escolha uma que termine em .onotebook.';

  @override
  String openFolderReadFailed(String reason) {
    return 'Não foi possível ler esse caderno. $reason';
  }

  @override
  String get openNoticeNotFound => 'Caderno não encontrado';

  @override
  String get openNoticeNotNotebook => 'Não é um caderno';

  @override
  String get openNoticeAdded => 'Caderno adicionado';

  @override
  String get openNoticeFailed => 'Não foi possível abrir o caderno';

  @override
  String get openNoticeUntouched => 'Seus outros cadernos não mudaram.';

  @override
  String openMissing(String title) {
    return 'Não foi possível abrir “$title” porque o arquivo de trabalho está faltando. Se ele estiver num disco ou pendrive, conecte-o e tente de novo. Suas notas estão seguras na pasta do caderno.';
  }

  @override
  String openBusy(String title) {
    return 'Não foi possível abrir “$title”. Outro programa pode estar usando-o, ou o disco pode estar cheio. Suas notas estão seguras. Tente de novo em instantes.';
  }

  @override
  String get openGone => 'Ele pode ter sido movido, renomeado ou apagado.';

  @override
  String get openUnreadable =>
      'Não foi possível ler esse arquivo. Outro programa pode estar usando-o, ou você pode não ter permissão.';

  @override
  String get openNotNotebook => 'Esse arquivo não é um caderno do Openote.';

  @override
  String get openWorkingFile =>
      'Isso é um arquivo de trabalho, não um caderno. Abra a pasta do caderno.';

  @override
  String openCopied(String title) {
    return 'Agora há uma cópia de “$title” nos seus cadernos. Suas alterações vão para a cópia, não para o arquivo que você abriu.';
  }

  @override
  String openAlready(String title) {
    return '“$title” já está aberto.';
  }

  @override
  String openDone(String title) {
    return '“$title” aberto.';
  }

  @override
  String notebookPointerNote(String title) {
    return 'Caderno do Openote: “$title”\n\nClique duas vezes neste arquivo para abri-lo.\n\nO caderno é esta pasta inteira, então mantenha os arquivos juntos. Para usá-lo nos seus outros dispositivos, guarde-o numa pasta na nuvem.';
  }

  @override
  String get openFolderAndroidHint =>
      'Escolha a pasta onde estão seus cadernos. No Google Drive costuma ser “Openote”. Depois toque em “Usar esta pasta”.';

  @override
  String get openFolderFound => 'Cadernos encontrados';

  @override
  String protectLockTitle(String title) {
    return 'Bloquear “$title”';
  }

  @override
  String protectLockedTitle(String title) {
    return '“$title” está bloqueada';
  }

  @override
  String get protectReadHint => 'Digite a senha para lê-la.';

  @override
  String get protectBetaHeadline =>
      'Beta: bloquear esconde a página. Ainda não a criptografa.';

  @override
  String get protectBetaBody =>
      'Quem consegue abrir os arquivos do seu caderno ainda pode lê-la. Uma senha esquecida não pode ser recuperada.';

  @override
  String get protectPasscode => 'Senha';

  @override
  String get protectPasscodeAgain => 'Repita a senha';

  @override
  String get protectAskAgain => 'Pedir de novo';

  @override
  String get protectLock => 'Bloquear';

  @override
  String get protectEnterPasscode => 'Digite uma senha.';

  @override
  String get protectMismatch => 'As senhas não coincidem.';

  @override
  String get protectWrong => 'Senha incorreta.';

  @override
  String get protectPolicyAlways => 'Sempre';

  @override
  String get protectPolicyTenMinutes => 'Depois de 10 minutos';

  @override
  String get protectPolicyOneHour => 'Depois de 1 hora';

  @override
  String get protectPolicySession => 'Quando o Openote reiniciar';

  @override
  String get linkTitleNew => 'Link';

  @override
  String get linkTitleEdit => 'Editar link';

  @override
  String get linkTextToShow => 'Texto exibido';

  @override
  String get linkNothingSelected => 'Nada foi selecionado.';

  @override
  String get linkAddress => 'Endereço';

  @override
  String get linkOrPage => 'ou criar link para uma página';

  @override
  String get linkRemove => 'Remover link';

  @override
  String get linkUpdate => 'Atualizar';

  @override
  String get linkInsert => 'Inserir';

  @override
  String get linkNeedWords => 'Dê ao link um texto para exibir.';

  @override
  String get linkBadAddress =>
      'O Openote não consegue abrir esse endereço. Tente um como https://example.com.';

  @override
  String get linkNoCaret => 'Clique primeiro onde o link deve ficar.';

  @override
  String get linkOneLine => 'Selecione palavras de uma só linha.';

  @override
  String get linkOnObject =>
      'Links ficam em palavras, não em imagens, tabelas ou cartões.';

  @override
  String get linkOnMaths => 'Links não podem ficar numa equação.';

  @override
  String get linkBrackets => 'Selecione palavras sem colchetes.';

  @override
  String get linkNested =>
      'Selecione palavras sem formatação ou clique dentro de um link para editá-lo.';

  @override
  String fileLinkTitle(String name) {
    return 'Abrir “$name”?';
  }

  @override
  String fileLinkFrom(String folder) {
    return 'De $folder neste dispositivo';
  }

  @override
  String fileLinkMissing(String name) {
    return '“$name” não está neste dispositivo.';
  }

  @override
  String get fileLinkRuns => 'Os links não podem abrir programas nem scripts.';

  @override
  String get fileLinkNetwork =>
      'Escolha algo neste dispositivo, não em uma rede.';

  @override
  String get settingsKeepRunning => 'Continuar em execução ao fechar a janela';

  @override
  String get settingsKeepRunningHint =>
      'A sincronização e os lembretes continuam.';

  @override
  String get backgroundTitle => 'O Openote continua sincronizando';

  @override
  String get backgroundBody =>
      'Ele fica aberto em segundo plano para que suas notas e lembretes continuem funcionando.';

  @override
  String get backgroundCloseCompletely => 'Fechar de vez';

  @override
  String get backgroundQuit => 'Sair';

  @override
  String get alertsTitle => 'Alertas de eventos';

  @override
  String get alertsIntro =>
      'O Openote pode avisar você antes de um evento. Escolha quais tipos. Ele deduz o tipo pelo nome do evento.';

  @override
  String get alertsPreset => 'Avisar-me 10 minutos antes dos eventos';

  @override
  String get alertsAllOff => 'Desativar todos';

  @override
  String get alertsWhileRunning =>
      'Os alertas só aparecem com o Openote aberto. Os perdidos ficam esperando aqui.';

  @override
  String get alertsAtStart => 'No início';

  @override
  String alertsMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get eventKindLecture => 'Aula teórica';

  @override
  String get eventKindTutorial => 'Tutoria';

  @override
  String get eventKindLab => 'Laboratório / prática';

  @override
  String get eventKindWorkshop => 'Oficina';

  @override
  String get eventKindSeminar => 'Seminário';

  @override
  String get eventKindExam => 'Prova / teste';

  @override
  String get eventKindMeeting => 'Reunião';

  @override
  String get eventKindOther => 'Outros';

  @override
  String get commonOk => 'OK';

  @override
  String get saveProblemNotAddedShort => 'Não foi possível adicionar';

  @override
  String get saveProblemNotAdded =>
      'Não foi possível salvar essa imagem ou arquivo, então ele não está no seu caderno. Verifique se o disco não está cheio ou somente leitura e adicione de novo.';

  @override
  String get saveProblemNotOnDriveShort => 'Ainda não está no Drive';

  @override
  String get saveProblemNotRecordedShort => 'Salvo, mas não sincronizado';

  @override
  String get saveProblemNotRecorded =>
      'Suas notas estão salvas, mas outros dispositivos e backups podem ficar para trás. Nada se perde.\n\nVerifique se o disco não está cheio ou somente leitura e se o seu app de nuvem terminou. O Openote tenta de novo sempre que você salva.';

  @override
  String get saveProblemPageShort => 'Esta página não foi salva';

  @override
  String get saveProblemPage =>
      'Suas alterações ainda estão na tela. Verifique se o disco não está cheio e se nenhum outro programa está com o caderno aberto. O Openote tenta de novo quando você digita.\n\nSe você fechar o Openote, ele fica aberto uma vez. Feche de novo e essas alterações se perdem.';

  @override
  String get saveProblemPicturesShort => 'Algumas imagens podem estar faltando';

  @override
  String saveProblemPictures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count imagens ou desenhos não foram encontrados neste dispositivo, então aparecem em branco. Eles voltam se outro dispositivo os sincronizar ou se você os adicionar de novo.\n\nVerifique se o disco não está cheio ou somente leitura e abra o caderno de novo.',
      one:
          '1 imagem ou desenho não foi encontrado neste dispositivo, então aparece em branco. Ele volta se outro dispositivo o sincronizar ou se você o adicionar de novo.\n\nVerifique se o disco não está cheio ou somente leitura e abra o caderno de novo.',
    );
    return '$_temp0';
  }

  @override
  String get saveProblemListLockedShort =>
      'A lista de cadernos é somente leitura';

  @override
  String get saveProblemNewerShort => 'Somente leitura. Atualize o Openote';

  @override
  String get saveProblemNewer =>
      'Um Openote mais recente alterou este caderno. Suas notas estão seguras, mas o que você digitar agora não é mantido.\n\nAtualize o Openote para editá-lo.';

  @override
  String get saveProblemListShort => 'Sua lista de cadernos não foi salva';

  @override
  String get saveProblemList =>
      'Sua lista de cadernos e suas configurações não foram salvas. Verifique o disco. Se você fechar o Openote, ele fica aberto uma vez.';

  @override
  String get mcpTitle => 'Acesso de IA';

  @override
  String get mcpIntro =>
      'Deixe um assistente de IA como o Claude ler e pesquisar suas notas, fazer perguntas e criar cartões. Só funciona neste dispositivo enquanto o Openote está aberto. Desfazer reverte tudo o que ele adicionar.';

  @override
  String get mcpPasscodeNote =>
      'Assistentes de IA não podem ver nem alterar nada que tenha senha, mesmo desbloqueado. Uma ferramenta que abra arquivos no seu dispositivo ainda poderia lê-lo.';

  @override
  String get mcpCouldNotStart => 'Não foi possível iniciar o acesso de IA.';

  @override
  String mcpReady(String lastUsed) {
    return 'Pronto. $lastUsed';
  }

  @override
  String get mcpNeverUsed =>
      'Nenhum assistente de IA usou desde que o Openote foi aberto.';

  @override
  String get mcpUsedJustNow => 'Usado por um assistente de IA agora mesmo.';

  @override
  String mcpUsedMinutesAgo(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Usado por um assistente de IA há $minutes minutos.',
      one: 'Usado por um assistente de IA há 1 minuto.',
    );
    return '$_temp0';
  }

  @override
  String mcpUsedHoursAgo(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'Usado por um assistente de IA há $hours horas.',
      one: 'Usado por um assistente de IA há 1 hora.',
    );
    return '$_temp0';
  }

  @override
  String get mcpUsedOverADay =>
      'Usado por um assistente de IA há mais de um dia.';

  @override
  String get mcpRestartHint =>
      'Se o seu assistente de IA já estiver aberto, reinicie-o.';

  @override
  String mcpClientIsSetUp(String name) {
    return '$name está configurado';
  }

  @override
  String mcpSetUpClient(String name) {
    return 'Configurar $name';
  }

  @override
  String get mcpClaudeApp => 'App do Claude';

  @override
  String get mcpChatGptApp => 'App do ChatGPT';

  @override
  String get mcpWebsiteNote =>
      'Os sites do ChatGPT e do Gemini não conseguem se conectar, pois não alcançam seu dispositivo. Use os apps ou as ferramentas de linha de comando.';

  @override
  String get mcpCopyAddress => 'Copiar endereço';

  @override
  String get mcpCopyConfiguration => 'Copiar configuração';

  @override
  String get mcpOtherTools => 'Outras ferramentas de IA (avançado)';

  @override
  String get mcpOtherToolsBody =>
      'Qualquer ferramenta compatível com MCP pode se conectar. A chave é uma senha, então só cole em ferramentas de confiança.';

  @override
  String mcpListening(String port) {
    return 'Escutando na porta $port, só neste dispositivo.';
  }

  @override
  String get mcpNotListening => 'Não está escutando.';

  @override
  String get mcpCliIntro =>
      'Para ferramentas de linha de comando, execute uma vez:';

  @override
  String get mcpCopyCommand => 'Copiar comando';

  @override
  String get mcpCopied =>
      'Copiado. Contém uma senha, então só cole nas suas próprias ferramentas.';

  @override
  String get mcpChatGptUnparsable =>
      'O arquivo de configurações do ChatGPT não foi alterado. Copie a configuração em Avançado e adicione você mesmo.';

  @override
  String get mcpSaveFailed => 'Não foi possível salvar a conexão.';

  @override
  String get mcpChatGptSetUp => 'Configurado. Reinicie o app do ChatGPT.';

  @override
  String get mcpChatGptSavedOnly =>
      'Salvo. Conecta assim que o app do ChatGPT ou o Codex for instalado.';

  @override
  String mcpClientUnreadable(String name) {
    return 'Não foi possível ler o arquivo de configurações do $name, então ele não foi alterado. Use os dados em Avançado.';
  }

  @override
  String mcpClientSetUp(String name) {
    return 'Configurado. Reinicie o $name se estiver aberto e tente “me faça perguntas sobre o que escrevi esta semana”.';
  }

  @override
  String mcpClientNotInstalled(String name) {
    return '$name não parece estar instalado. Conecta assim que estiver.';
  }

  @override
  String get timeNow => 'agora';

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
    return '$n mês';
  }

  @override
  String timeYearsShort(String n) {
    return '$n a';
  }

  @override
  String get countdownToday => 'hoje';

  @override
  String get countdownTomorrow => 'amanhã';

  @override
  String get countdownYesterday => 'ontem';

  @override
  String countdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dias',
      one: '1 dia',
    );
    return '$_temp0';
  }

  @override
  String countdownDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'há $count dias',
      one: 'há 1 dia',
    );
    return '$_temp0';
  }

  @override
  String get countdownPassed => 'já passou';

  @override
  String get monthsShort => 'jan,fev,mar,abr,mai,jun,jul,ago,set,out,nov,dez';

  @override
  String dateDayMonth(String day, String month) {
    return '$day de $month';
  }

  @override
  String dateDayMonthYear(String day, String month, String year) {
    return '$day de $month de $year';
  }

  @override
  String get gradeAgain => 'De novo';

  @override
  String get gradeHard => 'Difícil';

  @override
  String get gradeGood => 'Bom';

  @override
  String get gradeEasy => 'Fácil';

  @override
  String get deckThisPage => 'Esta página';

  @override
  String get deckThisSection => 'Esta seção';

  @override
  String get deckWholeNotebook => 'Caderno inteiro';

  @override
  String get studyAnkiText => 'Texto do Anki';

  @override
  String studyExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cartões exportados. No Anki, escolha Arquivo ▸ Importar.',
      one: '1 cartão exportado. No Anki, escolha Arquivo ▸ Importar.',
    );
    return '$_temp0';
  }

  @override
  String get studyForgetTitle => 'Redefinir a programação?';

  @override
  String studyForgetBody(String scope) {
    String _temp0 = intl.Intl.selectLogic(
      scope,
      {
        'page':
            'Todos os cartões desta página voltam a ser novos. Suas notas não mudam.',
        'section':
            'Todos os cartões desta seção voltam a ser novos. Suas notas não mudam.',
        'other':
            'Todos os cartões do caderno inteiro voltam a ser novos. Suas notas não mudam.',
      },
    );
    return '$_temp0';
  }

  @override
  String get studyForget => 'Redefinir';

  @override
  String studyResetCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cartões redefinidos.',
      one: '1 cartão redefinido.',
    );
    return '$_temp0';
  }

  @override
  String get studyEnd => 'Encerrar';

  @override
  String get studyDeckActions => 'Mais';

  @override
  String get studyExportAnki => 'Exportar para o Anki';

  @override
  String get studySetDeadline => 'Definir o prazo';

  @override
  String get studyChangeDeadline => 'Mudar o prazo';

  @override
  String get studyRemoveDeadline => 'Tirar o prazo';

  @override
  String get studyForgetSchedule => 'Redefinir a programação';

  @override
  String get studyDue => 'para revisar';

  @override
  String studyCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cartões',
      one: '1 cartão',
    );
    return '$_temp0';
  }

  @override
  String studyNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count novos',
      one: '1 novo',
    );
    return '$_temp0';
  }

  @override
  String get studyReview => 'Recapitular';

  @override
  String get studyAllCaughtUp => 'Tudo em dia.';

  @override
  String studyAllCaughtUpNext(String delay) {
    return 'Tudo em dia. Próximo cartão em $delay.';
  }

  @override
  String get studyPracticeAll => 'Praticar todos';

  @override
  String get studyPracticeNote => 'Praticar não muda sua programação.';

  @override
  String get studyThisSection => 'Recapitular esta seção';

  @override
  String studyDeadlineWhen(String when) {
    return 'Prazo $when';
  }

  @override
  String get studyKeepSchedule => 'Estes cartões mantêm a programação.';

  @override
  String get studyDeadlineGoodLuck => 'Todos os cartões vistos. Boa sorte.';

  @override
  String studyDeadlineUnseenToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count que você ainda não viu.',
    );
    return '$_temp0';
  }

  @override
  String studyAllSeen(String count) {
    return 'Todos os $count vistos. Continue assim.';
  }

  @override
  String studyToLearn(String count, String perDay) {
    return '$count para aprender. $perDay por dia dão conta.';
  }

  @override
  String get studyDeadlineToday => 'Prazo hoje';

  @override
  String get studySeen => 'Vistos';

  @override
  String studyNOfM(String n, String total) {
    return '$n de $total';
  }

  @override
  String get studyAddDeadline => 'Adicionar prazo';

  @override
  String studyReviewedToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count estudados hoje',
      one: '1 estudado hoje',
    );
    return '$_temp0';
  }

  @override
  String get studyNothingToday => 'Nada estudado hoje';

  @override
  String studyStreakAtRisk(String days) {
    return 'Sequência de $days dias. Recapitule hoje para mantê-la.';
  }

  @override
  String studyStreak(String days, String today) {
    return 'Sequência de $days dias · $today hoje';
  }

  @override
  String studyActivityTip(String days) {
    return 'Cartões recapitulados nos últimos $days dias';
  }

  @override
  String get studyDeck => 'Baralho';

  @override
  String get studyNoCards => 'Ainda não há cartões.';

  @override
  String get studyRecipeQuestion =>
      'Marque uma linha como Pergunta. Recue a resposta abaixo dela.';

  @override
  String get studyRecipeDefinition =>
      'Marque uma linha como Definição, escrita como “termo — significado”.';

  @override
  String get studyRecipeCloze =>
      'Ou realce parte de uma linha marcada para escondê-la.';

  @override
  String get studyCardsAreNotes => 'Edite a nota e o cartão dela muda também.';

  @override
  String studyReviewedCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cartões recapitulados.',
      one: '1 cartão recapitulado.',
    );
    return '$_temp0';
  }

  @override
  String studyStillDue(String count) {
    return '$count ainda para revisar neste baralho.';
  }

  @override
  String get studyNothingElseDue => 'Nada mais para revisar.';

  @override
  String studyNextCardIn(String delay) {
    return 'Próximo cartão em $delay.';
  }

  @override
  String studyNeedAnotherLook(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count precisam de outra olhada.',
      one: '1 precisa de outra olhada.',
    );
    return '$_temp0';
  }

  @override
  String get studyDeadlineTodayDot => 'Prazo hoje.';

  @override
  String studyUntilDeadline(String countdown) {
    return '$countdown até o prazo.';
  }

  @override
  String studyUntilDeadlineUnseen(String countdown, String count) {
    return '$countdown até o prazo · $count ainda não vistos.';
  }

  @override
  String studyReviewAgain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Recapitular esses de novo',
      one: 'Recapitular esse de novo',
    );
    return '$_temp0';
  }

  @override
  String get studyKeepGoing => 'Continuar';

  @override
  String get studyPracticeBadge => 'Prática';

  @override
  String get studyShowAnswer => 'Mostrar resposta';

  @override
  String get studyOpenNote => 'Abrir nota';

  @override
  String get studyAnswerHidden => 'Resposta oculta';

  @override
  String get studyAnswer => 'Resposta';

  @override
  String get cardQuestion => 'Pergunta';

  @override
  String get cardAnswer => 'Resposta';

  @override
  String get cardNoQuestion => 'Ainda sem pergunta';

  @override
  String get cardNoAnswer => 'Ainda sem resposta';

  @override
  String get cardTypeQuestion => 'Escreva a pergunta';

  @override
  String get cardTypeAnswer => 'Escreva a resposta';

  @override
  String get cardEditSide => 'Editar este lado';

  @override
  String get studyFillBlank => 'Preencha a lacuna';

  @override
  String studyDeadlineMenu(String when, String countdown) {
    return 'Prazo $when · $countdown';
  }

  @override
  String get deadlineTitle => 'Prazo';

  @override
  String deadlineTitleFor(String section) {
    return 'Prazo: $section';
  }

  @override
  String deadlineRemoved(String date) {
    return 'Prazo removido ($date).';
  }

  @override
  String get examUseDate => 'Usar esta data';

  @override
  String get examWhatTime => 'Que horas começa?';

  @override
  String get examDate => 'Data';

  @override
  String get examAddTime => 'Adicionar horário de início';

  @override
  String get examStarts => 'Começa';

  @override
  String get examNoTime => 'Sem horário';

  @override
  String get examTimeOptional => 'Opcional.';

  @override
  String get examShownOnDay => 'Aparece no dia.';

  @override
  String get examSet => 'Definir';

  @override
  String get weekdaysShort => 'seg,ter,qua,qui,sex,sáb,dom';

  @override
  String get weekdayInitials => 'S,T,Q,Q,S,S,D';

  @override
  String dateDayFull(String weekday, String day, String month) {
    return '$weekday, $day de $month';
  }

  @override
  String planMonthYear(String month, String year) {
    return '$month de $year';
  }

  @override
  String whenInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'em $count dias',
      one: 'em 1 dia',
    );
    return '$_temp0';
  }

  @override
  String get agendaOverdue => 'Atrasado';

  @override
  String get agendaToday => 'Hoje';

  @override
  String get agendaTomorrow => 'Amanhã';

  @override
  String get agendaThisWeek => 'Esta semana';

  @override
  String get agendaLater => 'Mais tarde';

  @override
  String get agendaDone => 'Concluído';

  @override
  String get planShowList => 'Mostrar lista';

  @override
  String get planShowMonth => 'Mostrar mês';

  @override
  String planRemindersAway(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lembretes enquanto você estava fora',
      one: '1 lembrete enquanto você estava fora',
    );
    return '$_temp0';
  }

  @override
  String planRemindersHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lembretes',
      one: 'Um lembrete',
    );
    return '$_temp0';
  }

  @override
  String get planDoneAll => 'Marcar tudo como feito';

  @override
  String planTimetableError(String error) {
    return 'Não foi possível atualizar o calendário, então a última cópia é mostrada. $error';
  }

  @override
  String planCalendarNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count problemas do calendário',
      one: '1 problema do calendário',
    );
    return '$_temp0';
  }

  @override
  String get planShowAll => 'Mostrar tudo';

  @override
  String get planNothingOnDay => 'Nada neste dia.';

  @override
  String get planDoneReminder => 'Marcar como feito';

  @override
  String get planEmptyHeadline => 'Nada com data ainda.';

  @override
  String get planEmptyBody =>
      'Prazos, lembretes e eventos do calendário aparecem aqui.';

  @override
  String get planAddReminder => 'Adicionar lembrete';

  @override
  String get planSubscribe => 'Adicionar calendário';

  @override
  String get planAddDate => 'Adicionar data';

  @override
  String get planMenuReminder => 'Lembrete';

  @override
  String get planMenuDeadline => 'Prazo';

  @override
  String get planMenuTask => 'Data de vencimento nesta página';

  @override
  String get planSettings => 'Configurações do planejador';

  @override
  String get planChangeTimetable => 'Mudar calendário';

  @override
  String get planRemoveTimetable => 'Remover calendário';

  @override
  String get planTimetable => 'Calendário';

  @override
  String planRefreshError(String name, String error) {
    return '$name: $error. Atualizar';
  }

  @override
  String planRefresh(String name) {
    return 'Atualizar $name';
  }

  @override
  String planRefreshUpdated(String name, String when) {
    return 'Atualizar $name (atualizado $when)';
  }

  @override
  String get planMoveToday => 'Mover para hoje';

  @override
  String get planMoveTomorrow => 'Mover para amanhã';

  @override
  String get planMoveWeek => 'Adiar uma semana';

  @override
  String get planDeleteReminder => 'Excluir lembrete';

  @override
  String get planClearDate => 'Limpar data';

  @override
  String get planReadOnly => 'Do seu calendário. Somente leitura.';

  @override
  String get planWhichSection => 'Qual seção?';

  @override
  String get planTagFirst => 'Marque primeiro uma linha desta página.';

  @override
  String get planWhichLine => 'Qual linha recebe a data de vencimento?';

  @override
  String get planEmptyLine => 'Linha vazia';

  @override
  String get planDueDate => 'Data de vencimento';

  @override
  String planReminderSet(String time, String when) {
    return 'Lembrete para $time $when.';
  }

  @override
  String get planTimetableAdded => 'Calendário adicionado.';

  @override
  String planCouldNotLoad(String error) {
    return 'Não foi possível carregar esse calendário. $error';
  }

  @override
  String get planAboutCalendar => 'Problemas do calendário';

  @override
  String get planAboutCalendarBody =>
      'Estas partes não puderam ser lidas com exatidão. Os horários estão no fuso horário deste dispositivo.';

  @override
  String get planPickDate => 'Escolher data';

  @override
  String get planSnooze => 'Adiar';

  @override
  String get planSnooze10 => '10 minutos';

  @override
  String get planSnoozeHour => '1 hora';

  @override
  String get planSnooze3Hours => '3 horas';

  @override
  String get planSnoozeTomorrow => 'Amanhã';

  @override
  String get planRemindMe => 'Lembrar-me';

  @override
  String get planReminderHint => 'Voltar à demonstração do 2.7';

  @override
  String get planIn30 => 'Em 30 min';

  @override
  String get planInHour => 'Em 1 hora';

  @override
  String get planThisEvening => 'Hoje à noite';

  @override
  String get planTomorrowMorning => 'Amanhã de manhã';

  @override
  String get planNudgeNote =>
      'Os lembretes aparecem enquanto o Openote está aberto. Um perdido fica esperando você.';

  @override
  String get planSubscribeBody =>
      'Cole o endereço privado do seu calendário, do Google Agenda, Outlook, Calendário da Apple ou outro. Geralmente termina em .ics. Não precisa entrar.';

  @override
  String get planReadOnlyNote =>
      'O Openote só lê seu calendário. Nunca o altera.';

  @override
  String get planSubscribeButton => 'Adicionar';

  @override
  String get planNow => 'Agora';

  @override
  String get planNext => 'Próximo';

  @override
  String get planThen => 'Depois';

  @override
  String get planUntitledEvent => 'Evento sem título';

  @override
  String planJoin(String provider) {
    return 'Entrar no $provider';
  }

  @override
  String planInMinutes(String minutes) {
    return 'em $minutes min';
  }

  @override
  String planAtTime(String time) {
    return 'às $time';
  }

  @override
  String planUntil(String time) {
    return 'até $time';
  }

  @override
  String planCouldNotOpenLink(String url) {
    return 'Não foi possível abrir esse link: $url';
  }

  @override
  String get planPrevMonth => 'Mês anterior';

  @override
  String get planNextMonth => 'Próximo mês';

  @override
  String alertWaiting(String count) {
    return '$count aguardando';
  }

  @override
  String alertWaitingMore(String count, String hidden) {
    return '$count aguardando · mais $hidden abaixo';
  }

  @override
  String alertWhileAway(String count) {
    return '$count enquanto você estava fora';
  }

  @override
  String get alertDismissAll => 'Dispensar tudo';

  @override
  String get alertDismiss => 'Dispensar';

  @override
  String get alertStartingNow => 'começando agora';

  @override
  String alertInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'em $count minutos',
      one: 'em 1 minuto',
    );
    return '$_temp0';
  }

  @override
  String alertWasDue(String time) {
    return 'Era para as $time';
  }

  @override
  String get runWarningTitle => 'Executar este código?';

  @override
  String get runWarningBody =>
      'O código roda no seu dispositivo, e o Openote não consegue isolá-lo totalmente. Só rode código em que você confia.';

  @override
  String get runWarningRun => 'Executar';

  @override
  String get runWarningDontRun => 'Não executar';

  @override
  String get runWarningDontShow => 'Não mostrar novamente';

  @override
  String get studyGettingReady => 'Preparando os cartões…';

  @override
  String get studyGettingReadyNote =>
      'Isso acontece uma vez e leva um instante.';

  @override
  String get agoJustNow => 'agora mesmo';

  @override
  String agoSeconds(int n) {
    return 'há $n s';
  }

  @override
  String agoMinutes(int n) {
    return 'há $n min';
  }

  @override
  String agoHours(int n) {
    return 'há $n h';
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
    return 'Caderno movido para $path. Abra-o a partir de lá nos seus outros dispositivos.';
  }

  @override
  String get syncMovedTitle => 'Mais um passo';

  @override
  String syncMovedBody(String folder) {
    return 'Seu caderno agora está em $folder.';
  }

  @override
  String get syncOpenFolder => 'Abrir pasta';

  @override
  String syncCouldNotOpen(String path) {
    return 'Não foi possível abrir $path.';
  }

  @override
  String get syncPickerConfirm => 'Sincronizar aqui';

  @override
  String get syncPhonePickerFailed =>
      'Não foi possível abrir o seletor de pastas.';

  @override
  String get syncStarting => 'Iniciando…';

  @override
  String get syncDriveDone => 'Adicionado ao Google Drive.';

  @override
  String get syncDriveKeepTitle => 'Manter no Google Drive';

  @override
  String get syncDriveKeepBody =>
      'Escolha uma pasta no Google Drive e toque em “Usar esta pasta”. Depois você poderá abrir o caderno nos seus outros dispositivos. Não precisa fazer login.';

  @override
  String get syncWorking => 'Trabalhando…';

  @override
  String get syncNotOnDriveYet => 'Ainda não está no Drive';

  @override
  String get syncInGoogleDrive => 'No Google Drive';

  @override
  String get syncDriveFailedBody =>
      'Suas alterações estão seguras neste dispositivo. Elas serão enviadas quando o Drive puder ser acessado.';

  @override
  String get syncCheckingDrive => 'Verificando o Drive…';

  @override
  String syncDriveAllIn(String when) {
    return 'Em dia. Verificado $when.';
  }

  @override
  String syncDevicesEdited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dispositivos o editaram no último mês.',
      one: '1 dispositivo o editou no último mês.',
    );
    return '$_temp0';
  }

  @override
  String get syncStatusBackedUp => 'Com backup';

  @override
  String syncTipSyncedWith(String where) {
    return 'Sincronizado com $where';
  }

  @override
  String syncTipSyncedDelayed(String where) {
    return 'Sincroniza com $where um minuto depois que você para de digitar';
  }

  @override
  String syncDevicesEditedTip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dispositivos o editaram no último mês',
      one: '1 dispositivo o editou no último mês',
    );
    return '$_temp0';
  }

  @override
  String get syncTipOpenElsewhere =>
      'Abra-o em outro dispositivo para sincronizar';

  @override
  String get syncTipBackedUp => 'Com backup, mas sem sincronizar';

  @override
  String get syncTipLocal =>
      'Só neste dispositivo. Coloque-o numa pasta na nuvem para usá-lo nos seus outros dispositivos.';

  @override
  String syncTipAlsoCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Também copiado para $count locais',
      one: 'Também copiado para 1 local',
    );
    return '$_temp0';
  }

  @override
  String get syncDriveOpenOnComputer =>
      'Para abri-lo em outro dispositivo, use lá Abrir de uma pasta.';

  @override
  String get syncCheckDriveNow => 'Verificar agora';

  @override
  String get driveOpenFirst => 'Abra este caderno primeiro.';

  @override
  String get driveAlready => 'Este caderno já está no Google Drive.';

  @override
  String get driveSaving => 'Salvando alterações…';

  @override
  String get driveChecking => 'Verificando a pasta…';

  @override
  String get driveCreating => 'Criando pasta…';

  @override
  String get driveSendingNotes => 'Enviando notas…';

  @override
  String driveSendingPicture(int done, int total) {
    return 'Enviando imagem $done de $total…';
  }

  @override
  String get driveFolderIsNotebook =>
      'Essa pasta é um caderno. Escolha a pasta onde ela está ou outra.';

  @override
  String get driveTooMany =>
      'Essa pasta tem cadernos demais com esse nome. Escolha outra.';

  @override
  String get driveAddFailed =>
      'Não foi possível adicionar o caderno a essa pasta. Verifique se você está on-line e permitiu o acesso e tente de novo.';

  @override
  String get syncBackUpHere => 'Fazer backup aqui';

  @override
  String get syncMirrorHere => 'Espelhar aqui';

  @override
  String get syncNoCloudFolders =>
      'Nenhuma pasta na nuvem encontrada. Instale um app de nuvem, como o Google Drive ou o OneDrive, ou escolha Outra pasta.';

  @override
  String get syncGitTitle => 'Sincronizar com git';

  @override
  String get syncAutoPull => 'Receber alterações automaticamente';

  @override
  String get syncAutoPullHint =>
      'Traz as alterações dos seus outros dispositivos';

  @override
  String get syncNoChanges => 'Nenhuma alteração ainda.';

  @override
  String syncLastChangeSeen(String when) {
    return 'Última alteração $when.';
  }

  @override
  String get syncNotWatching => 'As alterações não estão sendo acompanhadas.';

  @override
  String get syncWatchingAfterSave =>
      'O acompanhamento começa após o primeiro salvamento.';

  @override
  String get syncWatchFailed =>
      'Não foi possível acompanhar as alterações da pasta.';

  @override
  String syncWorkingFileTitle(String folder) {
    return 'O arquivo de trabalho está em $folder';
  }

  @override
  String get syncWorkingFileBody =>
      'Sincronizar esse arquivo pode danificar o caderno. Movê-lo para este dispositivo é seguro, e suas notas continuam sincronizando.';

  @override
  String get syncMoveWorkingFileOut => 'Mover arquivo de trabalho';

  @override
  String get syncWorkingFileDetails =>
      'O contêiner é um banco de dados SQLite em modo WAL. Os arquivos auxiliares -wal e -shm são replicados independentemente do arquivo principal, então um cliente que os copie fora de sincronia pode produzir um banco de dados corrompido que ainda assim passa no PRAGMA integrity_check (ADR-0006 §2). Mover copia o arquivo para o seu espaço de trabalho, faz antes o checkpoint do WAL, compara o SHA-256 das duas cópias e só então apaga o original e os auxiliares. A pasta .onotebook não é alterada.';

  @override
  String get syncWorkingFileMoved =>
      'Arquivo de trabalho movido para este dispositivo.';

  @override
  String syncInYourFolder(String folder) {
    return 'Em $folder';
  }

  @override
  String get syncNoOtherDevice =>
      'Para usá-lo em outro dispositivo, abra-o lá a partir da mesma pasta.';

  @override
  String get syncMoveElsewhere => 'Mover para outro lugar';

  @override
  String get syncBackup => 'Backup';

  @override
  String get syncMirror => 'Espelho';

  @override
  String syncMirrorUnreachable(String reason) {
    return 'A última cópia falhou. $reason';
  }

  @override
  String get syncRemoveCopy => 'Parar de copiar aqui';

  @override
  String get syncAddMirror => 'Adicionar espelho';

  @override
  String get syncAddBackup => 'Adicionar backup';

  @override
  String syncCopiedTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copiado para $count locais.',
      one: 'Copiado para 1 local.',
    );
    return '$_temp0';
  }

  @override
  String syncCopiesUnreachable(int bad, int total) {
    return 'Não foi possível copiar para $bad de $total locais. Veja a lista acima.';
  }

  @override
  String get syncRunNow => 'Copiar agora';

  @override
  String get syncUse => 'Usar';

  @override
  String get syncMeasuring => 'Medindo…';

  @override
  String get syncCouldNotTidy => 'Não foi possível liberar espaço.';

  @override
  String get syncStorageUndo => 'Desfazer a atualização do armazenamento';

  @override
  String get syncStorageUpdate => 'Atualizar o armazenamento';

  @override
  String get syncStorageUpdated => 'Armazenamento atualizado.';

  @override
  String get syncStorageReverted => 'Atualização do armazenamento desfeita.';

  @override
  String get syncUpdateTitle => 'Atualizar o armazenamento?';

  @override
  String get syncUpdateBody =>
      'O arquivo de trabalho vai para um local oculto neste dispositivo. Se a pasta do caderno não tiver tudo, nada muda.\n\nSuas páginas, arquivos, lixeira, sincronização, backups e versões anteriores continuam como estão.\n\nAs antigas cópias de cada página a cada dez minutos são apagadas para sempre. O resto pode ser desfeito aqui.';

  @override
  String get syncUpdateIt => 'Atualizar';

  @override
  String get syncUndoTitle => 'Desfazer a atualização do armazenamento?';

  @override
  String get syncUndoBody =>
      'O arquivo de trabalho volta para onde as versões antigas do Openote o procuram. Suas notas não mudam.\n\nAs cópias de página apagadas não podem voltar.';

  @override
  String get syncPutBack => 'Desfazer a atualização';

  @override
  String get syncNotCreatedYet => 'Ainda não criado';

  @override
  String get syncThisComputer => 'este dispositivo';

  @override
  String get syncLookingThroughNotes => 'Verificando vídeos…';

  @override
  String get syncVideosAllUsed => 'Nenhum vídeo sem uso.';

  @override
  String syncVideosUnused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vídeos sem uso',
      one: '1 vídeo sem uso',
    );
    return '$_temp0';
  }

  @override
  String get syncVideosCaveat =>
      'Vídeos ainda em uso em algum lugar são mantidos, assim como os adicionados no último mês. Não dá para desfazer.';

  @override
  String syncFreed(String size) {
    return '$size liberados.';
  }

  @override
  String get syncDeleteVideos => 'Apagar vídeos';

  @override
  String get syncLooking => 'Verificando arquivos…';

  @override
  String get syncNoLeftovers => 'Nenhum arquivo sem uso.';

  @override
  String syncLeftovers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos sem uso',
      one: '1 arquivo sem uso',
    );
    return '$_temp0';
  }

  @override
  String get syncSharedFolder => 'pasta na nuvem';

  @override
  String get syncLeftoversCaveat =>
      'Os arquivos numa pasta na nuvem são mantidos, pois outro dispositivo pode usá-los.';

  @override
  String get syncDeleteLeftovers => 'Apagar arquivos';

  @override
  String get syncGitPublicKey =>
      'Essa é uma chave pública. Escolha o arquivo sem “.pub” no final.';

  @override
  String get syncGitMissing => 'Instale o git em git-scm.com para usar isto.';

  @override
  String get syncGitIntro =>
      'Envia suas notas para um repositório git enquanto você trabalha.';

  @override
  String get syncGitSwitch => 'Sincronizar com git';

  @override
  String get syncGitOrExisting => 'ou use o seu';

  @override
  String get syncGitRemoteLabel => 'Endereço remoto';

  @override
  String get syncGitRemoteHelper =>
      'Deixe vazio para manter o histórico só neste dispositivo';

  @override
  String get syncGitUsualKey => 'Chave padrão';

  @override
  String get syncGitOtherKey => 'Escolher chave';

  @override
  String get syncGitChange => 'Alterar';

  @override
  String get syncGitUsualKeyBack => 'Usar a chave padrão';

  @override
  String get syncGitKeyNote =>
      'Só é necessário se esse servidor usar outra chave.';

  @override
  String get syncGitSyncing => 'Sincronizando…';

  @override
  String get syncGitSyncNow => 'Sincronizar agora';

  @override
  String syncGitSignedIn(String login) {
    return 'Conectado como $login. O token fica no cofre de senhas deste dispositivo e só é enviado ao GitHub.';
  }

  @override
  String get syncGitNoPassword =>
      'O Openote usa o login do git que já está neste dispositivo.';

  @override
  String get syncGhTitle => 'Colocar este caderno no GitHub';

  @override
  String get syncGhIntro =>
      'O Openote pode criar o repositório para você. Primeiro, crie um token no GitHub.';

  @override
  String syncGhNoBrowser(String url) {
    return 'Não foi possível abrir o navegador. Acesse $url para criar um token.';
  }

  @override
  String get syncGhConnect => 'Conectar o GitHub';

  @override
  String get syncGhPasteSteps =>
      'No final da página, clique em “Generate token” e cole o token aqui. Ele só pede acesso “repo”.';

  @override
  String get syncGhPasteLabel => 'Token';

  @override
  String get syncGhChecking => 'Verificando…';

  @override
  String get syncGhConnectButton => 'Conectar';

  @override
  String get syncGhRepoName => 'Nome do repositório';

  @override
  String get syncGhPrivate => 'Privado';

  @override
  String get syncGhPrivateYes => 'Só você pode vê-lo';

  @override
  String get syncGhPublicWarn =>
      'Qualquer pessoa na internet pode ler estas notas.';

  @override
  String get syncGhCreate => 'Criar repositório';

  @override
  String get syncGhSignOut => 'Sair';

  @override
  String get gitPasteToken => 'Cole seu token do GitHub.';

  @override
  String get gitTokenRejected =>
      'O GitHub não aceitou esse token. Verifique se ele está completo e não expirou.';

  @override
  String get gitTokenNotSaved =>
      'Não foi possível salvar o token no cofre de senhas deste dispositivo, por isso você não está conectado.';

  @override
  String get gitTokenNotSavedLinux =>
      'Instalar o “libsecret-tools” costuma resolver.';

  @override
  String get gitTokenNoCreate =>
      'Esse token não pode criar repositórios. Ele precisa de acesso “repo”.';

  @override
  String get gitConnectFirst => 'Conecte o GitHub primeiro.';

  @override
  String get gitOpenFirst => 'Abra um caderno primeiro.';

  @override
  String get gitCreating => 'Criando repositório…';

  @override
  String gitSending(String name) {
    return 'Enviando para $name…';
  }

  @override
  String gitSent(String name) {
    return 'Enviado para $name.';
  }

  @override
  String gitCreatedNotSent(String name, String reason) {
    return '$name foi criado, mas não foi possível enviar suas notas. Clique em Sincronizar agora. $reason';
  }

  @override
  String gitCreateFailed(String reason) {
    return 'Não foi possível criar o repositório. $reason';
  }

  @override
  String get gitNameTaken => 'Esse nome já está em uso. Escolha outro.';

  @override
  String gitUnreachable(String reason) {
    return 'Não foi possível acessar o GitHub. $reason';
  }

  @override
  String get gitBadReply => 'Não foi possível ler a resposta do GitHub.';

  @override
  String gitRefused(String reason) {
    return 'O GitHub recusou esses dados. $reason';
  }

  @override
  String gitHubError(int code, String reason) {
    return 'Erro $code do GitHub. $reason';
  }

  @override
  String gitSyncFailed(String reason) {
    return 'Não foi possível sincronizar. $reason';
  }

  @override
  String get gitTokenExpired =>
      'O GitHub recusou o token deste dispositivo. Conecte o GitHub de novo em Cadernos ▸ Avançado.';

  @override
  String get gitNeedsToken =>
      'Para enviar alterações, conecte o GitHub neste dispositivo em Cadernos ▸ Avançado.';

  @override
  String gitRepoDescription(String title) {
    return 'Caderno do Openote: $title';
  }

  @override
  String get joinGitTitle => 'Abrir do git';

  @override
  String get joinGitBody =>
      'Cole o endereço do repositório de um caderno do Openote. A partir daí ele fica sincronizado.';

  @override
  String get joinGitAddress => 'Endereço do repositório';

  @override
  String joinGitSignedIn(String login) {
    return 'Conectado como $login.';
  }

  @override
  String get joinGitNeedsAccount =>
      'Para um repositório privado, conecte primeiro o GitHub em Cadernos ▸ Avançado.';

  @override
  String get joinGitDownloading => 'Baixando…';

  @override
  String get joinGitPasteAddress => 'Cole um endereço de repositório.';

  @override
  String get joinGitNotNotebook =>
      'Esse repositório não é um caderno do Openote.';

  @override
  String get joinGitNeedsSignIn =>
      'Esse repositório exige login. Conecte o GitHub e tente de novo.';

  @override
  String get joinGitNotFound =>
      'Não foi possível encontrar esse repositório. Verifique o endereço e a conta conectada.';

  @override
  String get joinGitUnreachable =>
      'Não foi possível acessar esse endereço. Verifique sua conexão.';

  @override
  String joinGitFetchFailed(String reason) {
    return 'Não foi possível baixá-lo. $reason';
  }

  @override
  String get syncNameSaveFailed => 'Não foi possível salvar esse nome.';

  @override
  String get deviceWindows => 'Dispositivo Windows';

  @override
  String get deviceLinux => 'Dispositivo Linux';

  @override
  String get deviceAndroid => 'Dispositivo Android';

  @override
  String get deviceApple => 'iPhone ou iPad';

  @override
  String get deviceOther => 'Outro dispositivo';

  @override
  String get syncNameLabel => 'Nome do dispositivo';

  @override
  String get syncNameNote =>
      'Quem compartilha um caderno vê este nome ao lado das suas alterações.';

  @override
  String get cloudCaveatGoogleDrive =>
      'Clique com o botão direito na pasta do caderno ▸ “Acesso off-line” ▸ “Disponível off-line” para que suas notas abram mais rápido e sem conexão.';

  @override
  String get cloudCaveatGoogleDriveMac =>
      'Clique com o botão direito na pasta do caderno ▸ “Disponível off-line” para que suas notas abram mais rápido e sem conexão.';

  @override
  String get cloudCaveatOneDrive =>
      'Clique com o botão direito na pasta do caderno ▸ “Sempre manter neste dispositivo” para que suas notas abram mais rápido e sem conexão.';

  @override
  String get cloudCaveatOneDriveMac =>
      'Clique com o botão direito na pasta do caderno ▸ “Sempre manter neste dispositivo” para que suas notas abram mais rápido e sem conexão.';

  @override
  String get cloudCaveatICloud =>
      'Com a tecla Control pressionada, clique na pasta do caderno ▸ “Manter Downloads” para que suas notas abram mais rápido e sem conexão.';

  @override
  String get cloudCaveatDropbox =>
      'Clique com o botão direito na pasta do caderno ▸ “Tornar disponível off-line” para que suas notas abram mais rápido e sem conexão.';

  @override
  String cloudCaveatOther(String service) {
    return 'No $service, mantenha a pasta do caderno disponível off-line para que suas notas abram mais rápido e sem conexão.';
  }

  @override
  String get nbdDifferentFolder => 'Outra pasta';

  @override
  String get nbdMoveFolder => 'Mover para pasta';

  @override
  String get nbdBackups => 'Backups';

  @override
  String get nbdAdvanced => 'Avançado';

  @override
  String get nbdGitOpenFirst => 'Abra este caderno para configurar o git.';

  @override
  String get nbdOnlyHereHint =>
      'Coloque-o numa pasta na nuvem para usá-lo nos seus outros dispositivos.';

  @override
  String nbdDuplicateFailed(String reason) {
    return 'Não foi possível duplicar o caderno. $reason';
  }

  @override
  String get nbdYourCloud => 'sua nuvem';

  @override
  String nbdRemoveBody(String service) {
    return 'Ele fica em $service e nos seus outros dispositivos. Abra-o de novo em “Encontrados na sua nuvem”.';
  }

  @override
  String get nbRemoveElsewhereBody => 'Ele fica nos seus outros dispositivos.';

  @override
  String get nbdOnlyNotebook =>
      'Este é o seu único caderno. Adicione outro primeiro.';

  @override
  String get nbdRefuseUnsaved =>
      'Não foi possível salvar suas últimas alterações, então o caderno não foi removido.';

  @override
  String nbdRefuseUnsent(String service) {
    return 'Suas últimas alterações ainda não estão em $service, então o caderno não foi removido. Tente de novo quando estiver online.';
  }

  @override
  String get nbdRefuseNotCloud =>
      'O caderno não foi removido. Ele não está numa pasta na nuvem, então você não poderia abri-lo de novo.';

  @override
  String nbdBinTitle(String title) {
    return 'Mover “$title” para a lixeira?';
  }

  @override
  String nbdBinBody(int days) {
    return 'Você pode restaurá-lo por $days dias.';
  }

  @override
  String nbdBinBodyShared(int days, String service) {
    return 'Vai para a lixeira deste dispositivo por $days dias. Fica em $service e nos seus outros dispositivos, a menos que você o apague em todos os lugares.';
  }

  @override
  String get nbdHide => 'Ocultar da barra lateral';

  @override
  String get nbdShow => 'Mostrar na barra lateral';

  @override
  String nbdColour(String name) {
    return 'Cor: $name';
  }

  @override
  String get colourCoral => 'Coral';

  @override
  String get colourBrass => 'Latão';

  @override
  String get colourLime => 'Lima';

  @override
  String get colourFern => 'Feto';

  @override
  String get colourSky => 'Céu';

  @override
  String get colourInk => 'Tinta';

  @override
  String get colourOrchid => 'Orquídea';

  @override
  String get colourRose => 'Rosa';

  @override
  String get nbmOnThisComputer => 'Neste dispositivo';

  @override
  String get nbmFound => 'Encontrados na sua nuvem';

  @override
  String get nbmWhereLooks => 'Onde o Openote procura';

  @override
  String get nbmLooksIntro =>
      'O Openote só procura nas pastas marcadas. Desmarcar uma não muda nada dentro dela.';

  @override
  String get nbmAddFolder => 'Adicionar pasta';

  @override
  String get nbmThisComputerOnly => 'Só este dispositivo';

  @override
  String get nbmCheck => 'Verificar cadernos';

  @override
  String get nbmImport => 'Importar';

  @override
  String get nbmAdd => 'Adicionar caderno';

  @override
  String get nbmNewEmpty => 'Novo caderno';

  @override
  String get nbmKeepLargest => 'O maior';

  @override
  String get nbmOpenNow => 'Aberto agora';

  @override
  String get settingsNotebooks => 'Cadernos e sincronização';

  @override
  String get settingsNotebooksHint =>
      'Onde vive cada caderno e como se sincroniza.';

  @override
  String get navNotebooksHeader => 'Cadernos';

  @override
  String navFoldNotebook(String name) {
    return 'Recolher $name';
  }

  @override
  String navUnfoldNotebook(String name) {
    return 'Expandir $name';
  }

  @override
  String get navNotebookSynced => 'Sincronizado';

  @override
  String get navNotebookMenu => 'Menu do caderno';

  @override
  String get navNotebooksPlace => 'Gerenciar';

  @override
  String get navRevealHidden => 'Mostrar cadernos ocultos';

  @override
  String get navTuckHidden => 'Ocultar de novo';

  @override
  String get navHidePages => 'Ocultar barra lateral';

  @override
  String get navShowPages => 'Mostrar páginas';

  @override
  String get nbmDragToReorder => 'Arraste para reordenar';

  @override
  String get nbdSpaceTitle => 'Arquivos e espaço';

  @override
  String nbdSpaceTotal(String size) {
    return '$size no total';
  }

  @override
  String get nbdPartVideos => 'Vídeos';

  @override
  String get nbdPartChanges => 'Alterações';

  @override
  String get nbdPartPages => 'Páginas';

  @override
  String get nbdSpaceKeep =>
      'Não apague esses arquivos por conta própria. Isso pode danificar o caderno e você pode perder notas.';

  @override
  String nbdHalfSynced(String folder) {
    return 'Só uma parte deste caderno está em $folder, por isso ele não está sincronizando. Mova-o para outra pasta.';
  }

  @override
  String get nbdTidyUp => 'Arrumar';

  @override
  String get nbdServerHeading => 'Seu próprio servidor';

  @override
  String get nbdOwnServer =>
      'Aponte o Syncthing, o Nextcloud ou o rsync para a pasta do caderno. Serve qualquer coisa que copie arquivos.';

  @override
  String get nbdLocations => 'Localizações';

  @override
  String get nbdLocFile => 'Arquivo de trabalho';

  @override
  String get nbdLocFolder => 'Pasta do caderno';

  @override
  String get nbdStorageHeading => 'Armazenamento';

  @override
  String get expTitle => 'Exportar';

  @override
  String get expScopePage => 'Página';

  @override
  String get expScopeSection => 'Seção';

  @override
  String get expScopeGroup => 'Grupo';

  @override
  String get expScopeNotebook => 'Caderno';

  @override
  String expWholePageGroup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Esta página e suas $count subpáginas',
      one: 'Esta página e sua subpágina',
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
      zero: 'Nenhuma página',
    );
    return '$_temp0';
  }

  @override
  String get expNow => 'Uma cópia tal como está agora.';

  @override
  String get expPdf => 'PDF';

  @override
  String get expPdfLine => 'Um documento, com as páginas por ordem.';

  @override
  String get expMd => 'Markdown';

  @override
  String get expMdLine =>
      'Arquivos simples num zip. Sem escrita à mão nem desenhos.';

  @override
  String get expOpenote => 'Arquivo do Openote';

  @override
  String get expOpenoteLine =>
      'Abre como um caderno novo no Openote. Não fica nada de fora.';

  @override
  String get expMore => 'Mais formatos para uma página';

  @override
  String get expSave => 'Salvar como';

  @override
  String get expNothing => 'Nada para exportar.';

  @override
  String expLockedOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas bloqueadas ficaram de fora.',
      one: '1 página bloqueada ficou de fora.',
    );
    return '$_temp0';
  }

  @override
  String get expMissing =>
      'Alguns arquivos ainda não chegaram da nuvem, então a cópia não os tem.';

  @override
  String expWorking(int done, int total) {
    return 'Exportando a página $done de $total…';
  }

  @override
  String get navMenuExport => 'Exportar';

  @override
  String get nbmOpenCopy => 'Abrir arquivo do Openote';

  @override
  String copyArrived(String title) {
    return '“$title” foi aberto como um caderno novo.';
  }

  @override
  String get copyUnreadable =>
      'Isso não é um arquivo do Openote, ou está danificado. Nada foi adicionado.';

  @override
  String get copyNewer =>
      'Esse arquivo foi criado por um Openote mais recente. Atualize o Openote para abri-lo.';

  @override
  String get copyEmpty => 'Esse arquivo não tem páginas. Nada foi adicionado.';

  @override
  String get nbdFreeUp => 'Liberar espaço';

  @override
  String get nbdFreeingUp => 'Liberando espaço…';

  @override
  String get nbdFreeUpTitle => 'Liberar espaço?';

  @override
  String get nbdFreeUpBody =>
      'Isso deixa o arquivo de trabalho menor. Nada muda nas suas páginas.\n\nO Openote verifica primeiro se cada imagem está segura na pasta do caderno.\n\nDepois lista os vídeos e arquivos sem uso para você escolher.';

  @override
  String get nbdFreeUpNothing => 'Nada para liberar.';

  @override
  String dropMoveToNotebook(String notebook) {
    return 'Mover para “$notebook”';
  }

  @override
  String navMoveDone(String name, String notebook) {
    return '“$name” foi movido para “$notebook”. Há uma cópia na lixeira do caderno anterior.';
  }

  @override
  String navMoveUnreadable(String name) {
    return 'Não foi possível mover “$name” porque alguns arquivos dele não podem ser lidos. Nada mudou.';
  }

  @override
  String get navMoveReadOnly =>
      'Não foi possível mover. Um destes cadernos foi criado por um Openote mais recente. Atualize o Openote e tente de novo.';

  @override
  String navMoveAlreadyThere(String name) {
    return 'Não foi possível mover “$name”. Esse caderno já tem uma cópia.';
  }

  @override
  String navMoveFailed(String name) {
    return 'Não foi possível mover “$name”. Continua onde estava.';
  }

  @override
  String dropMoveToEndOfNotebook(String notebook) {
    return 'Mover para o fim de “$notebook”';
  }

  @override
  String expSizeAbout(String size) {
    return 'Cerca de $size depois de salvo';
  }

  @override
  String get expMdFolder => 'Salvar como pasta de arquivos em vez de um zip';

  @override
  String get nbdPartVideosTip => 'Vídeos e gravações';

  @override
  String get nbdPartChangesTip =>
      'Cada alteração, guardada para o histórico e a sincronização';

  @override
  String get nbdPartPagesTip => 'Suas páginas, prontas para abrir';

  @override
  String get syncAddMirrorTip => 'Uma cópia atualizada em outro lugar';

  @override
  String get syncAddBackupTip => 'Cópias datadas, mais próximas as recentes';

  @override
  String backupEveryMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'A cada $count minutos',
      one: 'A cada minuto',
    );
    return '$_temp0';
  }

  @override
  String backupEveryHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'A cada $count horas',
      one: 'A cada hora',
    );
    return '$_temp0';
  }

  @override
  String backupEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'A cada $count dias',
      one: 'Todos os dias',
    );
    return '$_temp0';
  }

  @override
  String backupEveryWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'A cada $count semanas',
      one: 'Toda semana',
    );
    return '$_temp0';
  }

  @override
  String backupKeepCopies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Manter $count cópias',
      one: 'Manter 1 cópia',
    );
    return '$_temp0';
  }

  @override
  String binBackupsGoToo(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Os $count backups dele em $folder também são apagados.',
      one: 'O backup dele em $folder também é apagado.',
    );
    return '$_temp0';
  }

  @override
  String get binBackupsStay =>
      'Os backups dele neste dispositivo também ficam.';

  @override
  String get binEmptyBackupsToo =>
      'Os backups dos cadernos nela também são apagados.';

  @override
  String get versionsTitle => 'Versões anteriores';

  @override
  String versionsOf(String name) {
    return '“$name”';
  }

  @override
  String get versionsNow => 'Agora';

  @override
  String get versionsNowBody =>
      'É assim que está agora. Escolha um momento anterior para comparar.';

  @override
  String get versionsYesterday => 'Ontem';

  @override
  String versionsWhen(String day, String time) {
    return '$day, $time';
  }

  @override
  String versionsTimeRange(String start, String end) {
    return 'das $start às $end';
  }

  @override
  String get versionsPageMade => 'Página criada';

  @override
  String get versionsSectionMade => 'Seção criada';

  @override
  String get versionsGroupMade => 'Grupo criado';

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
  String get versionsReading => 'Lendo o histórico…';

  @override
  String get versionsNoneTitle => 'Ainda não há versões anteriores';

  @override
  String get versionsNoneBody => 'Elas aparecem aqui depois que isto mudar.';

  @override
  String versionsLockedTitle(String name) {
    return '“$name” está bloqueado';
  }

  @override
  String get versionsLockedBody =>
      'Desbloqueie para ver as versões anteriores.';

  @override
  String get versionsCantTitle =>
      'Não foi possível reconstruir isto a partir do histórico';

  @override
  String get versionsCantBody =>
      'Nada foi alterado. Estes backups têm o caderno, e cada um abre como um caderno novo.';

  @override
  String get versionsCantNoBackups =>
      'Nada foi alterado. Adicione um backup em Arquivos e espaço para guardar cópias.';

  @override
  String get versionsSame => 'Nada está diferente de agora.';

  @override
  String versionsBoxesDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count caixas estão diferentes agora.',
      one: '1 caixa está diferente agora.',
    );
    return '$_temp0';
  }

  @override
  String versionsPagesDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas estão diferentes agora.',
      one: '1 página está diferente agora.',
    );
    return '$_temp0';
  }

  @override
  String versionsSectionsDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seções estão diferentes agora.',
      one: '1 seção está diferente agora.',
    );
    return '$_temp0';
  }

  @override
  String versionsBoxesAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Desde então, $count caixas foram adicionadas.',
      one: 'Desde então, 1 caixa foi adicionada.',
    );
    return '$_temp0';
  }

  @override
  String get versionsShowChanges => 'Mostrar alterações';

  @override
  String get versionsChanged => 'Alterado desde então';

  @override
  String get versionsRemoved => 'Removido desde então';

  @override
  String get versionsAdded => 'Adicionado desde então';

  @override
  String get versionsMoved => 'Movido desde então';

  @override
  String get versionsRestored => 'Restaurado';

  @override
  String versionsNowIn(String name) {
    return 'Agora em “$name”';
  }

  @override
  String get versionsInBin => 'Na lixeira';

  @override
  String versionsAndSubpages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'E $count subpáginas',
      one: 'E 1 subpágina',
    );
    return '$_temp0';
  }

  @override
  String versionsInsideDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas estão diferentes',
      one: '1 página está diferente',
    );
    return '$_temp0';
  }

  @override
  String get versionsShow => 'Mostrar como era';

  @override
  String get versionsRestoreCopy => 'Restaurar como cópia';

  @override
  String get versionsRestoreAll => 'Restaurar tudo';

  @override
  String versionsConfirmTitle(String name, String when) {
    return 'Restaurar “$name” para $when?';
  }

  @override
  String versionsConfirmBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas voltam a ser como eram.',
      one: '1 página volta a ser como era.',
    );
    return '$_temp0';
  }

  @override
  String versionsConfirmReturns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas ou seções voltam.',
      one: '1 página ou seção volta.',
    );
    return '$_temp0';
  }

  @override
  String versionsConfirmToBin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas ou seções vão para a lixeira.',
      one: '1 página ou seção vai para a lixeira.',
    );
    return '$_temp0';
  }

  @override
  String get versionsConfirmUndo => 'Você pode desfazer isso.';

  @override
  String versionsRestoredNotice(String name, String when) {
    return '“$name” restaurado para $when.';
  }

  @override
  String versionsCopyName(String name, String date) {
    return '$name ($date)';
  }

  @override
  String versionsCopiedNotice(String name, String date) {
    return '“$name” copiado como estava em $date.';
  }

  @override
  String get backupNoNotebook =>
      'Não foi possível abrir este backup, pois ele não tem arquivo de caderno. Nada foi alterado. Tente um mais recente.';

  @override
  String get backupsHeading => 'Backups';

  @override
  String backupCopies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cópias datadas',
      one: '1 cópia datada',
    );
    return '$_temp0';
  }

  @override
  String get versionsUndoChangedSince =>
      'Não foi possível desfazer, pois isso mudou desde então. Nada foi alterado. Restaure pelo Versões anteriores.';

  @override
  String get versionsUndoFailed =>
      'Não foi possível desfazer. Nada foi alterado. Restaure pelo Versões anteriores.';

  @override
  String get versionsChangedSinceOpen =>
      'Isto mudou desde que você abriu. A comparação agora está atualizada.';

  @override
  String get backupOnThisDevice => 'Neste dispositivo';

  @override
  String get versionsRestoreBox => 'Restaurar caixa';

  @override
  String get saveProblemListLocked =>
      'Um Openote mais recente usou sua lista de cadernos por último. Os cadernos que você adicionar, renomear ou apagar agora serão esquecidos na próxima inicialização.\n\nAtualize o Openote para resolver isso.';

  @override
  String get listRepaired =>
      'Sua lista de cadernos foi reparada automaticamente.';

  @override
  String get storageNeedsUpdate => 'Atualize o Openote primeiro. Nada mudou.';

  @override
  String get storageNoFolder =>
      'Não foi possível abrir a pasta do caderno. Nada mudou.';

  @override
  String storagePicturesNotSafe(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count imagens ou desenhos ainda não estão seguros na pasta do caderno. Deixe o caderno aberto por um minuto e tente de novo.',
      one:
          '1 imagem ou desenho ainda não está seguro na pasta do caderno. Deixe o caderno aberto por um minuto e tente de novo.',
    );
    return '$_temp0';
  }

  @override
  String get storageReopen =>
      'Feche o caderno, abra-o de novo e tente outra vez.';

  @override
  String get storageNotOpen => 'Abra o caderno primeiro.';

  @override
  String get storageBusy =>
      'O Openote está ocupado com um caderno. Tente de novo quando terminar.';

  @override
  String get storageNoSpaceCheck =>
      'Não foi possível verificar o espaço livre, então nada mudou.';

  @override
  String storageNeedsSpace(String needed, String free) {
    return 'Isso precisa de $needed livres, e o disco tem $free. Nada mudou.';
  }

  @override
  String get storageInUse =>
      'Outra coisa está usando este caderno. Feche-a e tente de novo.';

  @override
  String get storageFreeUpFailed =>
      'Não foi possível terminar de liberar espaço. Suas imagens e desenhos estão seguros.';

  @override
  String get storageAlreadyUpdated => 'Já atualizado.';

  @override
  String get storageAlreadyUndone => 'Já desfeito.';

  @override
  String get storageHistoryUnreadable =>
      'Não foi possível ler o histórico do caderno. Nada mudou.';

  @override
  String get storageNoHistory =>
      'Ainda não há histórico. Altere algo e tente de novo.';

  @override
  String storageHistoryMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Faltam $count páginas ou seções no histórico, então nada mudou.',
      one: 'Falta 1 página ou seção no histórico, então nada mudou.',
    );
    return '$_temp0';
  }

  @override
  String get storageUpdateFailed =>
      'Não foi possível atualizar o armazenamento. Suas notas não mudaram.';

  @override
  String get storageUndoFailed =>
      'Não foi possível desfazer a atualização. Suas notas não mudaram.';

  @override
  String get storagePartUnreadable =>
      'Não foi possível ler parte deste caderno, então nada foi removido. Tente de novo em instantes.';

  @override
  String get storageStillSaving =>
      'Ainda salvando. Tente de novo em instantes.';

  @override
  String get storageChangesArriving =>
      'Ainda estão chegando alterações. Tente de novo em instantes.';

  @override
  String get storageDeletionsUnreadable =>
      'Não foi possível verificar as exclusões recentes, então nenhum vídeo foi removido.';

  @override
  String get storageShrinkFailed => 'Não foi possível reduzir a escrita à mão.';

  @override
  String get storageUpdatingTables => 'Atualizando tabelas…';

  @override
  String get storageShrinkingHandwriting => 'Reduzindo a escrita à mão…';

  @override
  String get storageHandwritingShrunk => 'Escrita à mão reduzida.';

  @override
  String get barHeading2 => 'Título 2';

  @override
  String get barHeading3 => 'Título 3';

  @override
  String get eraserArea => 'Área';

  @override
  String get eraserStroke => 'Traço';

  @override
  String get inkShapeFreehand => 'À mão livre';

  @override
  String get inkShapeLine => 'Linha (segure Shift para mantê-la reta)';

  @override
  String get inkShapeArrow => 'Seta (segure Shift para mantê-la reta)';

  @override
  String get inkShapeRectangle => 'Retângulo (segure Shift para um quadrado)';

  @override
  String get inkShapeEllipse => 'Elipse (segure Shift para um círculo)';

  @override
  String get inkShapeTriangle => 'Triângulo';

  @override
  String get colourAutomatic => 'Automático';

  @override
  String get colourAutomaticTip =>
      'Escuro em páginas claras, claro em páginas escuras';

  @override
  String get colourMore => 'Mais cores';

  @override
  String get colourSuggested => 'Sugeridas';

  @override
  String get colourGrid => 'Cores';

  @override
  String get colourMine => 'Minhas cores';

  @override
  String get colourMineAdd => 'Criar uma cor';

  @override
  String get colourKept => 'Salva em “Minhas cores”';

  @override
  String get colourUse => 'Usar';

  @override
  String get colourRemove => 'Remover';

  @override
  String get colourRemoveTip => 'Remover de “Minhas cores”';

  @override
  String get colourRemoved => 'Cor removida';

  @override
  String get colourNoHighlight => 'Sem destaque';

  @override
  String get colourNoBackground => 'Sem fundo';

  @override
  String get colourBrightness => 'Brilho';

  @override
  String get colourWheel => 'Roda de cores';

  @override
  String get colourBlue => 'Azul';

  @override
  String get colourRed => 'Vermelho';

  @override
  String get colourGreen => 'Verde';

  @override
  String get colourPurple => 'Roxo';

  @override
  String get colourGold => 'Dourado';

  @override
  String get colourYellow => 'Amarelo';

  @override
  String get colourPink => 'Rosa';

  @override
  String get touchDrawAutoTip =>
      'Os dedos param de desenhar quando você usa uma caneta';

  @override
  String get colourHighlightTitle => 'Cor do realce';

  @override
  String get fontSearch => 'Pesquisar fontes';

  @override
  String get fontNoMatch => 'Nenhuma fonte encontrada.';

  @override
  String get fontDefault => 'Padrão';

  @override
  String get fontSample =>
      'Zebras caolhas de Java querem passar fax para moças gigantes de New York';

  @override
  String get objectRowSwitchToCanvas => 'Mudar para tela';

  @override
  String get objectRowSwitchToPages => 'Mudar para páginas';

  @override
  String get barUpdateOpenote => 'Atualizar o Openote';

  @override
  String get barMore => 'Mais';

  @override
  String get menuPin => 'Fixar';

  @override
  String get menuUnpin => 'Soltar';

  @override
  String get menuPinAllPdf => 'Fixar todas as páginas do PDF';

  @override
  String get menuUnpinAllPdf => 'Soltar todas as páginas do PDF';

  @override
  String menuPinnedPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas fixadas.',
      one: '1 página fixada.',
    );
    return '$_temp0';
  }

  @override
  String menuUnpinnedPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas soltas.',
      one: '1 página solta.',
    );
    return '$_temp0';
  }

  @override
  String get menuSavePicture => 'Salvar imagem como';

  @override
  String get menuOpenPdf => 'Abrir PDF';

  @override
  String get menuShowAsWindow => 'Mostrar como janela';

  @override
  String get menuChangeToLink => 'Mudar para link';

  @override
  String get menuBackgroundColour => 'Cor de fundo';

  @override
  String get menuRemoveBackground => 'Remover o fundo';

  @override
  String get menuCut => 'Recortar';

  @override
  String get menuPaste => 'Colar';

  @override
  String get menuGroup => 'Agrupar';

  @override
  String get menuUngroup => 'Desagrupar';

  @override
  String get menuBringToFront => 'Trazer para a frente';

  @override
  String get menuSendToBack => 'Enviar para trás';

  @override
  String get menuDelete => 'Apagar';

  @override
  String get menuDeleteKey => 'Del';

  @override
  String get pageBackground => 'Fundo da página';

  @override
  String get pictureNotHere =>
      'Essa imagem ainda não chegou. Tente de novo depois que sincronizar.';

  @override
  String get pdfNotHere =>
      'Esse PDF ainda não chegou. Tente de novo depois que sincronizar.';

  @override
  String savedTo(String path) {
    return 'Salvo em $path.';
  }

  @override
  String get dropToAdd => 'Solte para adicionar';

  @override
  String dropAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens adicionados.',
      one: '1 item adicionado.',
    );
    return '$_temp0';
  }

  @override
  String get dropNoFolders =>
      'Não é possível adicionar pastas. Solte arquivos.';

  @override
  String get dropFailed => 'Não foi possível adicionar.';

  @override
  String linkCouldNotOpen(String address) {
    return 'Não foi possível abrir $address.';
  }

  @override
  String get windowTitle => 'Janela';

  @override
  String get windowExplain => 'Uma visão ao vivo de parte de outra página.';

  @override
  String get windowFindPage => 'Procurar uma página';

  @override
  String get windowNoMatch => 'Nenhuma página encontrada.';

  @override
  String get windowChangePage => 'Mudar de página';

  @override
  String windowDragOver(String title) {
    return 'Arraste sobre “$title” para escolher o que mostrar.';
  }

  @override
  String windowThisPage(String title) {
    return '$title (esta página)';
  }

  @override
  String get windowWholePage => 'Página inteira';

  @override
  String get windowDragArea => 'Arraste para escolher uma área';

  @override
  String get windowAreaChosen => 'Área escolhida';

  @override
  String get windowInsert => 'Inserir janela';

  @override
  String get windowNewer => 'Atualize o Openote para ver esta janela.';

  @override
  String get windowPageDeleted => 'A página desta janela foi apagada.';

  @override
  String get windowOwnPage =>
      'Uma janela não pode mostrar a própria página inteira.';

  @override
  String get windowNothingYet => 'Nada para mostrar ainda.';

  @override
  String get windowHasPasscode => 'Esta página tem senha.';

  @override
  String windowOpen(String title) {
    return 'Abrir “$title”';
  }

  @override
  String get windowInBin => 'Esta página está na lixeira';

  @override
  String windowDeletedTitle(String title) {
    return '$title (apagada)';
  }

  @override
  String get windowDeletedPage => 'Página apagada';

  @override
  String get panelTags => 'Marcadores';

  @override
  String get panelOutline => 'Estrutura';

  @override
  String get panelLinks => 'Links';

  @override
  String panelClose(String panel) {
    return 'Fechar $panel';
  }

  @override
  String a11yCodeBox(String code) {
    return 'Caixa de código. $code';
  }

  @override
  String a11yEquation(String equation) {
    return 'Equação. $equation';
  }

  @override
  String a11yFile(String name) {
    return 'Arquivo: $name';
  }

  @override
  String a11yFlashcard(String question) {
    return 'Cartão: $question';
  }

  @override
  String a11yGraph(String equation) {
    return 'Gráfico de $equation';
  }

  @override
  String a11yEvaluate(String equation) {
    return 'Avaliar $equation';
  }

  @override
  String get a11yUnknownBox => 'Caixa desconhecida';

  @override
  String get pageTitleHint => 'Título da página';

  @override
  String pageTitleA11y(String title) {
    return 'Título da página: $title';
  }

  @override
  String canvasDuplicate(String keys) {
    return 'Duplicar ($keys)';
  }

  @override
  String get tableHeader => 'Cabeçalho';

  @override
  String dateDayFullYear(
      String weekday, String day, String month, String year) {
    return '$weekday, $day de $month de $year';
  }

  @override
  String get exportPageFailed =>
      'Esta página não pôde ser exportada. Abra-a no Openote e exporte-a sozinha.';

  @override
  String expPagesPictured(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count páginas foram incluídas como imagens, porque não puderam ser desenhadas normalmente.',
      one:
          '1 página foi incluída como imagem, porque não pôde ser desenhada normalmente.',
    );
    return '$_temp0';
  }

  @override
  String expPagesNotExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count páginas não puderam ser exportadas. Abra cada uma e exporte-a sozinha.',
      one: '1 página não pôde ser exportada. Abra-a e exporte-a sozinha.',
    );
    return '$_temp0';
  }

  @override
  String get planUntitledSection => 'Seção sem título';

  @override
  String get planRepeats => 'Repete. As datas seguintes não são mostradas.';

  @override
  String get planOnline => 'online';

  @override
  String get calNoAddress => 'Cole um endereço de calendário.';

  @override
  String get calUnreadableFile => 'Não foi possível ler esse arquivo.';

  @override
  String get calNotAddress => 'Isso não é um endereço da web.';

  @override
  String calTooBig(String size) {
    return 'Esse calendário é grande demais. O limite é $size MB.';
  }

  @override
  String get calNotCalendar => 'Esse endereço não é um calendário.';

  @override
  String get calNeedsPassword =>
      'Esse calendário pede senha. Use o endereço privado dele. No Google Agenda: Configurações ▸ sua agenda ▸ “Endereço secreto no formato iCal”.';

  @override
  String get calNotFound =>
      'Não há nada nesse endereço. Verifique se não expirou.';

  @override
  String get calBusy =>
      'O servidor do calendário está ocupado. Tente de novo em alguns minutos.';

  @override
  String get calServerProblem =>
      'O servidor do calendário está com problema. Tente de novo mais tarde.';

  @override
  String calStatus(String code) {
    return 'Não foi possível carregar o calendário (erro $code).';
  }

  @override
  String get calUnreachable =>
      'Não foi possível acessar esse endereço. Verifique-o e sua conexão.';

  @override
  String get calInsecure =>
      'Não foi possível conectar com segurança a esse servidor.';

  @override
  String get calTimeout => 'O servidor demorou demais para responder.';

  @override
  String get calUnfinished =>
      'O calendário não terminou de baixar. Baixe o arquivo .ics e cole a localização dele aqui.';

  @override
  String get calUnknown => 'Não foi possível carregar o calendário.';

  @override
  String get exportFolderExists => 'Essa pasta já existe.';

  @override
  String get importThisFolder => 'Importar esta pasta';

  @override
  String get exportColumn => 'Coluna';

  @override
  String get exportWindowLocked => 'Janela para uma página bloqueada';

  @override
  String exportWindowOnto(String title) {
    return 'Janela: $title';
  }

  @override
  String get exportMdNoDrawing =>
      'O Markdown não consegue mostrar o desenho desta página. Exporte-a como PDF para vê-lo.';

  @override
  String get importTitle => 'Importando notas';

  @override
  String get importArriveNote =>
      'As páginas aparecem na barra lateral conforme chegam. Você já pode usá-las.';

  @override
  String get importHide => 'Ocultar';

  @override
  String get importStop => 'Parar importação';

  @override
  String importPagesOf(int done, int total) {
    return '$done de $total páginas';
  }

  @override
  String get importFailedTitle => 'A importação falhou';

  @override
  String get importCancelledTitle => 'Importação cancelada';

  @override
  String get importReadyTitle => 'Caderno pronto';

  @override
  String get importOpenNotebook => 'Abrir caderno';

  @override
  String get importNoLocation => 'Não foi possível ler esse arquivo.';

  @override
  String importFileDone(String what) {
    return 'Importado: $what.';
  }

  @override
  String importFileDoneSkipped(String what, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importado: $what. Não foi possível ler $count seções.',
      one: 'Importado: $what. Não foi possível ler 1 seção.',
    );
    return '$_temp0';
  }

  @override
  String get importNothingReadable =>
      'Não foi possível ler nada nesse arquivo.';

  @override
  String get importFileFailed => 'Não foi possível importar o arquivo.';

  @override
  String importLostSections(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seções, serão tentadas de novo',
      one: '1 seção, será tentada de novo',
    );
    return '$_temp0';
  }

  @override
  String importLostPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas, serão tentadas de novo',
      one: '1 página, será tentada de novo',
    );
    return '$_temp0';
  }

  @override
  String importLostInk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'escrita à mão em $count páginas',
      one: 'escrita à mão em 1 página',
    );
    return '$_temp0';
  }

  @override
  String importLostPictures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count imagens',
      one: '1 imagem',
    );
    return '$_temp0';
  }

  @override
  String importLostFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos',
      one: '1 arquivo',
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
      other: '$n imagens',
      one: '1 imagem',
    );
    return '$_temp0';
  }

  @override
  String arrivalStrokes(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n traços à mão',
      one: '1 traço à mão',
    );
    return '$_temp0';
  }

  @override
  String arrivalTags(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n marcadores',
      one: '1 marcador',
    );
    return '$_temp0';
  }

  @override
  String listAnd(String first, String last) {
    return '$first e $last';
  }

  @override
  String importCsvCapped(int count, int total, int rows, int columns) {
    return '$count de $total linhas importadas. Uma tabela comporta até $rows × $columns.';
  }

  @override
  String get importUntitledNotebook => 'Caderno sem título';

  @override
  String get importUnnamedSection => 'Seção';

  @override
  String get importUnnamedPage => 'Página importada';

  @override
  String get importUnnamedFile => 'Arquivo';

  @override
  String get importOneNoteSection => 'Seção do OneNote';

  @override
  String get importReadingSection => 'Lendo a seção…';

  @override
  String importPageOf(int done, int total) {
    return 'Importando a página $done de $total…';
  }

  @override
  String unfinishedStopped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importação parada com $count páginas faltando.',
      one: 'Importação parada com 1 página faltando.',
    );
    return '$_temp0';
  }

  @override
  String get unfinishedStoppedSome =>
      'Importação parada com algumas páginas faltando.';

  @override
  String unfinishedArriving(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ainda importando: faltam $count páginas.',
      one: 'Ainda importando: falta 1 página.',
    );
    return '$_temp0';
  }

  @override
  String get unfinishedArrivingSome => 'Algumas páginas ainda vão chegar.';

  @override
  String get unfinishedFinishNow => 'Terminar agora';

  @override
  String get unfinishedLeave => 'Não terminar';

  @override
  String get graphSignedOut =>
      'Sua sessão da Microsoft expirou. Entre de novo.';

  @override
  String get graphNoSignInSetUp =>
      'Esta cópia do Openote não consegue entrar na Microsoft.';

  @override
  String get graphNoBrowser =>
      'Não foi possível abrir o navegador para entrar.';

  @override
  String get graphSignInUnfinished =>
      'A entrada não foi concluída, então nada foi importado.';

  @override
  String get graphSignInMismatch =>
      'Essa entrada não correspondia, então foi recusada.';

  @override
  String get graphUnreachable =>
      'Não foi possível acessar a Microsoft. Verifique sua internet. As páginas importadas estão seguras.';

  @override
  String get graphUnreadableReply =>
      'Não foi possível ler a resposta da Microsoft.';

  @override
  String get graphNotApproved =>
      'Sua organização não aprovou o Openote. Talvez um administrador precise permitir.';

  @override
  String get graphAppRefused =>
      'A Microsoft recusou esta cópia do Openote. Não é sua conta. Relate o problema.';

  @override
  String get graphNeedsPermission =>
      'O Openote precisa da sua permissão para ler seus cadernos.';

  @override
  String get graphSignInRefused => 'A Microsoft não concluiu a entrada.';

  @override
  String get graphBusy => 'A Microsoft está ocupada. Tente de novo mais tarde.';

  @override
  String get graphReadFailed => 'Não foi possível ler do OneNote.';

  @override
  String get graphNotebookRefused =>
      'A Microsoft não deixa o Openote ler esse caderno.';

  @override
  String get graphNotebookGone => 'Esse caderno não está mais no OneNote.';

  @override
  String get graphStopped => 'Parado.';

  @override
  String get graphPageFailed => 'A entrada falhou';

  @override
  String get graphPageSignedIn => 'Conectado';

  @override
  String get graphPageClose => 'Você pode fechar esta aba.';

  @override
  String get graphPageBack => 'Você pode fechar esta aba e voltar ao Openote.';

  @override
  String get graphLinkNotUnderstood =>
      'Isso não é um link do OneNote. Cole o link inteiro.';

  @override
  String get graphLinkNotOpenable =>
      'A Microsoft não conseguiu abrir esse link. Ele pode ter expirado ou você pode não ter acesso.';

  @override
  String get graphWrongAccountKind =>
      'Esse link precisa de outro tipo de conta. Use outra conta.';

  @override
  String get graphLinkPersonalSoon =>
      'Links para cadernos pessoais ainda não estão prontos. Use um arquivo.';

  @override
  String get graphLinkNotPublic =>
      'Esse link pede login. Peça a quem o criou que o compartilhe com qualquer pessoa que tenha o link e cole-o de novo.';

  @override
  String get graphNoBrowserComponent =>
      'Este dispositivo não tem a parte do navegador de que o Openote precisa para links. Use um arquivo.';

  @override
  String get oneNoteLinkPartHidden =>
      'Uma parte deste caderno não está compartilhada pelo link. Peça a quem o criou que compartilhe tudo.';

  @override
  String get linkStageOpening => 'Abrindo o link…';

  @override
  String get linkStageWaiting => 'Aguardando a Microsoft mostrar o caderno…';

  @override
  String get linkStageListing => 'Listando os arquivos do caderno…';

  @override
  String linkStageDownloading(int done, int total) {
    return 'Baixando a seção $done de $total…';
  }

  @override
  String linkStageReading(int done, int total) {
    return 'Lendo a seção $done de $total…';
  }

  @override
  String linkAmountOf(int done, int total) {
    return '$done de $total MB';
  }

  @override
  String get linkStageSlow =>
      'Ainda em andamento. A Microsoft está demorando para responder.';

  @override
  String get graphLinkStalled =>
      'A Microsoft parou de responder. Verifique sua conexão e tente de novo.';

  @override
  String get linkTryAgain => 'Tentar novamente';

  @override
  String get pictureMissingWhy => 'Esta imagem não está no arquivo.';

  @override
  String get graphNoBrowserLinux =>
      'Os links precisam do WebKitGTK. Instale “libwebkit2gtk-4.1-0” (Debian, Ubuntu) ou “webkit2gtk4.1” (Fedora) e tente de novo.';

  @override
  String get oneNoteLinkHint => 'Cole o link aqui';

  @override
  String graphMicrosoftSaid(String reason) {
    return 'A Microsoft disse: $reason';
  }

  @override
  String get updateDownloadBroken =>
      'O download não terminou ou está danificado, então nada foi instalado. Verifique sua internet e tente de novo.';

  @override
  String get updateNotVerified =>
      'Não foi possível confirmar que esta atualização vem do Openote, então nada foi instalado. Verifique sua internet e tente de novo, ou baixe manualmente.';

  @override
  String get updateInstallerFailed => 'Não foi possível iniciar o instalador.';

  @override
  String get updateReadMore => 'Leia mais na página de download.';

  @override
  String get updateShowMore => 'Mostrar mais';

  @override
  String get updateShowLess => 'Mostrar menos';

  @override
  String shellSaveProblemTip(String problem) {
    return '$problem Pressione para ver detalhes.';
  }

  @override
  String get penTestInstructions =>
      'Desenhe na caixa, aproxime a caneta e aperte os botões dela. Depois copie os resultados no seu relatório.';

  @override
  String get penTestDrawHere => 'Desenhe e passe a caneta aqui';

  @override
  String get keyCtrl => 'Ctrl';

  @override
  String get keyShift => 'Shift';

  @override
  String get keyEnter => 'Enter';

  @override
  String get keyEsc => 'Esc';

  @override
  String get keySpace => 'Espaço';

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
  String get keyMenu => 'Tecla de menu';

  @override
  String get keyRightClick => 'Clique direito';

  @override
  String get kmAnywhere => 'Em qualquer lugar';

  @override
  String get kmWriting => 'Escrita';

  @override
  String get kmPage => 'Página';

  @override
  String get kmEquations => 'Equações';

  @override
  String get kmTables => 'Tabelas';

  @override
  String get kmCodeBoxes => 'Caixas de código';

  @override
  String get kmBoards => 'Quadros';

  @override
  String get kmPdf => 'Visualizador de PDF';

  @override
  String get kmFind => 'Procurar';

  @override
  String get kmKeysAfterWord => 'Tab depois de uma palavra';

  @override
  String get kmKeysJustType => 'Comece a digitar';

  @override
  String get kmKeysWrap => '( \" * … com texto selecionado';

  @override
  String kmKeysSymbol(String space) {
    return 'Barra invertida, um nome e $space';
  }

  @override
  String get kmKeysSlash => '/ e um número';

  @override
  String kmKeysEqualsSpace(String space) {
    return '= e $space';
  }

  @override
  String kmKeysLeaveTable(String esc) {
    return '$esc, ou ↓ na última linha';
  }

  @override
  String kmKeysAddCard(String enter, String label) {
    return '$enter em “$label”';
  }

  @override
  String get boardAddCard => 'Adicionar um cartão';

  @override
  String get kmThisList => 'Esta lista';

  @override
  String get kmNextPrevPage => 'Próxima página / anterior';

  @override
  String get kmNextPrevSection => 'Próxima seção / anterior';

  @override
  String get kmNewPage => 'Nova página depois desta';

  @override
  String get kmNewSubpage => 'Nova subpágina';

  @override
  String get kmSidebar => 'Ocultar ou mostrar a barra lateral';

  @override
  String get kmNewEquation =>
      'Nova equação, ou transformar as palavras selecionadas em uma';

  @override
  String get kmNewEquationLine => 'Nova equação em linha própria';

  @override
  String get kmMoveAround =>
      'Alternar entre a barra lateral, a barra de ferramentas, a página, o painel e os pop-ups';

  @override
  String kmReview(String review, String enter, String del) {
    return '$review (só em inglês). ↑ e ↓ movem, $enter aceita, $del ignora';
  }

  @override
  String get kmMenu => 'Abrir o menu aqui, ou o da caixa selecionada';

  @override
  String get kmBack => 'Voltar um passo';

  @override
  String get kmBoldItalicUnderline => 'Negrito / itálico / sublinhado';

  @override
  String get kmTableOrIndent =>
      'Começar uma tabela. No início de uma linha, recuar';

  @override
  String get kmItalicLadder => 'Itálico. De novo para negrito, depois ambos';

  @override
  String get kmMarkdownLadders =>
      'Código / subscrito, depois tachado / sobrescrito / itálico, depois negrito / equação';

  @override
  String get kmSubSuper => 'Subscrito / sobrescrito (H₂O, x²)';

  @override
  String get kmColour => 'Colorir a seleção. De novo para remover';

  @override
  String get kmCase => 'Seleção em MAIÚSCULAS. De novo para minúsculas';

  @override
  String get menuChangeCase => 'Maiúsculas/minúsculas';

  @override
  String kmTagLine(String tags) {
    return 'Marcar a linha: $tags';
  }

  @override
  String get kmPaste => 'Colar';

  @override
  String get kmUnicode => 'Trocar um caractere pelo código U+';

  @override
  String get kmWrap => 'Colocá-los em volta da seleção';

  @override
  String get kmSelectNextBox => 'Selecionar a próxima caixa / anterior';

  @override
  String get kmSelectNearest => 'Selecionar a caixa mais próxima nessa direção';

  @override
  String get kmEditBox => 'Editar a caixa selecionada';

  @override
  String get kmWriteInBox => 'Escrever na caixa selecionada';

  @override
  String kmMoveBox(String shift) {
    return 'Mover a caixa (adicione $shift para 1 px)';
  }

  @override
  String get kmTools => 'Selecionar, Texto, Caneta, Marca-texto, Borracha';

  @override
  String get kmCopyBoxes => 'Copiar / recortar / colar caixas';

  @override
  String get kmDuplicateBox => 'Duplicar a caixa';

  @override
  String get kmGroup => 'Agrupar / desagrupar';

  @override
  String get kmDelete => 'Excluir a seleção';

  @override
  String get kmRedo => 'Refazer';

  @override
  String get kmPrint => 'Imprimir a página';

  @override
  String get kmZoom => 'Aproximar / afastar';

  @override
  String get kmResetZoom => 'Redefinir o zoom';

  @override
  String get kmEqStart => 'Nova equação';

  @override
  String get kmEqFinish => 'Terminar e continuar escrevendo';

  @override
  String get kmEqNextEmpty => 'Próxima caixa vazia / anterior';

  @override
  String get kmEqLeftRight => 'Avançar, entrando em frações e raízes';

  @override
  String get kmEqUpDown => 'Alternar entre cima e baixo, ou entre linhas';

  @override
  String get kmEqSymbols => 'Símbolos pelo nome, como \\alpha ou \\sqrt';

  @override
  String get kmEqFraction => 'Uma fração, como 1/2';

  @override
  String get kmEqBecome => 'Viram ≤ ≥ ≠ →';

  @override
  String get kmEqSpace => 'Um espaço, ou concluir o nome de um símbolo';

  @override
  String get kmEqBackspace => 'Entrar numa fração ou raiz antes de apagar';

  @override
  String get kmSubSuperShort => 'Subscrito / sobrescrito';

  @override
  String get kmEqClipboard => 'Copiar, recortar ou colar como LaTeX';

  @override
  String get kmNewRow => 'Nova linha';

  @override
  String get kmNewColumn => 'Nova coluna';

  @override
  String get kmEqAnswer => 'Adicionar o resultado';

  @override
  String get kmTableTab =>
      'Próxima célula / anterior. Na última, adiciona uma linha';

  @override
  String get kmTableArrows => 'Mover entre células';

  @override
  String get kmTableEnter => 'Célula abaixo. Na última, adiciona uma linha';

  @override
  String get kmTableNewLine => 'Nova linha na célula';

  @override
  String get kmTableLeave => 'Sair da tabela';

  @override
  String get kmTableMenu => 'Inserir ou excluir uma linha ou coluna';

  @override
  String get kmIndent => 'Recuar';

  @override
  String get kmBoardOpen => 'Abrir o quadro. De novo para editar um cartão';

  @override
  String get kmBoardArrows => 'Mover entre cartões e colunas';

  @override
  String get kmBoardMove => 'Mover o cartão';

  @override
  String get kmBoardNew => 'Novo cartão';

  @override
  String get kmBoardDelete => 'Excluir o cartão';

  @override
  String get kmBoardLeave => 'Sair do quadro';

  @override
  String kmStudyShow(String good) {
    return 'Mostrar resposta. De novo para $good';
  }

  @override
  String kmStudyGrade(String grades) {
    return 'Avaliar: $grades';
  }

  @override
  String get kmStudySave => 'Salvar o cartão';

  @override
  String get kmPdfPage => 'Página anterior / próxima';

  @override
  String get kmFirstLast => 'Primeira / última página';

  @override
  String get kmScroll => 'Rolar';

  @override
  String get kmSelectAllCopy => 'Selecionar tudo / copiar';

  @override
  String get kmFindOpen => 'Abrir a barra de pesquisa';

  @override
  String get kmFindMatch => 'Próximo resultado / anterior';

  @override
  String get startBlockedTitle => 'O Openote não consegue salvar nesta pasta';

  @override
  String get startBlockedGuarded =>
      'O “Acesso controlado a pastas” da Segurança do Windows está bloqueando o Openote.';

  @override
  String get startBlockedDenied =>
      'O Openote não tem permissão para salvar aqui.';

  @override
  String get startBlockedFailed => 'O Openote não conseguiu salvar aqui.';

  @override
  String get startNotebooksIn => 'Seus cadernos estão em:';

  @override
  String get startNotesSafe => 'Suas notas estão seguras e inalteradas.';

  @override
  String get startCopying => 'Copiando seus cadernos…';

  @override
  String get startCopyNotebooks => 'Copiar cadernos';

  @override
  String startCopiesTo(String folder) {
    return 'Copia para $folder. Os originais ficam.';
  }

  @override
  String get startCopyFailed => 'Não foi possível copiar os cadernos.';

  @override
  String get startAllowHere => 'Ou permita que o Openote salve aqui';

  @override
  String get startAllowSteps =>
      '1. Abra Segurança do Windows e depois Proteção contra vírus e ameaças.\n2. Em Proteção contra ransomware, escolha Gerenciar a proteção contra ransomware.\n3. Escolha Permitir um aplicativo por meio do Acesso controlado a pastas, depois Adicionar um aplicativo permitido, e selecione o Openote.\n4. Abra o Openote de novo.';

  @override
  String get startFailedTitle => 'O Openote não conseguiu iniciar';

  @override
  String get startFailedBody =>
      'Suas notas não foram afetadas. Relate o problema e inclua os detalhes abaixo.';

  @override
  String get nbSomeInkLeftOut =>
      ' Parte da escrita à mão não pôde ser lida e foi deixada de fora.';

  @override
  String get insertPickerFailed =>
      'Não foi possível abrir o seletor de arquivos.';

  @override
  String get insertTableNoRows => 'Esse arquivo não tem linhas.';

  @override
  String get insertVideoFailed => 'Não foi possível adicionar o vídeo.';

  @override
  String get insertNoOtherPages => 'Ainda não há outras páginas.';

  @override
  String get insertOpeningPdf => 'Abrindo o PDF…';

  @override
  String insertImportingPage(int done, int total) {
    return 'Importando a página $done de $total…';
  }

  @override
  String get commonDetails => 'Detalhes';

  @override
  String get fileOpenInApp => 'Abrir no seu app de costume';

  @override
  String get commonSaveCopy => 'Salvar uma cópia';

  @override
  String get pdfOpenToRead => 'Abrir para ler e copiar';

  @override
  String pdfPagesOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas. Abra para ler e copiar.',
      one: '1 página. Abra para ler e copiar.',
    );
    return '$_temp0';
  }

  @override
  String get linkCantOpen => 'O Openote não consegue abrir este link';

  @override
  String get linkOpenFailed => 'Não foi possível abrir o link.';

  @override
  String get fileMissing => 'O arquivo está faltando.';

  @override
  String get fileTooBigToImport =>
      'Este arquivo é grande demais para ser trazido.';

  @override
  String get fileNotReadableToImport => 'Não foi possível ler este arquivo.';

  @override
  String get fileNoApp =>
      'Nenhum app neste dispositivo abre esse tipo de arquivo. Salve uma cópia.';

  @override
  String get videoNoApp =>
      'Nenhum app neste dispositivo abre esse tipo de arquivo.';

  @override
  String get fileOpenFailed => 'Não foi possível abrir o arquivo.';

  @override
  String get fileRunTitle => 'Executar este arquivo?';

  @override
  String get fileRunBody =>
      'Este arquivo é um programa, então abri-lo o executa. Só execute se souber o que é e de onde veio.';

  @override
  String get fileSaveCopyInstead => 'Salvar uma cópia';

  @override
  String get fileRunIt => 'Executar';

  @override
  String get copyFailed => 'Não foi possível salvar a cópia.';

  @override
  String get pdfNotHereYet => 'Ainda não chegou. Pode estar sincronizando.';

  @override
  String get pictureMissing => 'Imagem faltando';

  @override
  String get videoDefaultName => 'Gravação';

  @override
  String get videoClosePlayer => 'Fechar o player';

  @override
  String get videoPlayHere => 'Reproduzir aqui';

  @override
  String get videoOpenInPlayer => 'Abrir no seu player de costume';

  @override
  String get videoWhyCantPlay => 'Por que não dá para reproduzir aqui?';

  @override
  String get videoNoFile => 'Este vídeo não tem arquivo';

  @override
  String get videoNotInCopy => 'Este vídeo não está nesta cópia do caderno';

  @override
  String get videoPlayFailed => 'Não foi possível reproduzir este vídeo.';

  @override
  String get videoPlay => 'Reproduzir';

  @override
  String get videoPause => 'Pausar';

  @override
  String get videoMute => 'Silenciar';

  @override
  String get videoUnmute => 'Ativar som';

  @override
  String get videoFullScreen => 'Tela cheia';

  @override
  String get videoExitFullScreen => 'Sair da tela cheia';

  @override
  String get videoPosition => 'Posição no vídeo';

  @override
  String videoPlaysElsewhere(String size) {
    return '$size · reproduz no seu player de costume';
  }

  @override
  String get videoNeedsPackage => 'Para reproduzir aqui falta mais um pacote';

  @override
  String videoLinuxAdvice(String commands) {
    return 'O Openote reproduz vídeo com a libmpv, que não está instalada.\n\n$commands\n\nOs pacotes .deb e .rpm a instalam sozinhos. Isso costuma acontecer só quando o Openote foi descompactado à mão.';
  }

  @override
  String get mediaLinkTitle => 'Adicionar um vídeo ou link';

  @override
  String get mediaLinkBody =>
      'Um link abre no navegador. Use para um vídeo no YouTube ou em outro site.';

  @override
  String get mediaLinkNeedsHttp =>
      'Use um endereço web que comece com http ou https.';

  @override
  String get mediaLinkName => 'Nome (opcional)';

  @override
  String get mediaLinkExample => 'Aula 7: Tabelas-verdade';

  @override
  String get mediaLinkChooseFile => 'Escolher um arquivo';

  @override
  String get mediaLinkAdd => 'Adicionar link';

  @override
  String get mediaCopying => 'Copiando para o caderno';

  @override
  String get mediaCopyStopClose => 'Parar e fechar';

  @override
  String get mediaCopyKeep => 'Continuar copiando';

  @override
  String get mediaCopyLeaveBody =>
      'Se você fechar agora, a cópia é interrompida e a parte copiada é removida.';

  @override
  String get mediaCopyLeaveTitle => 'Um vídeo ainda está sendo copiado';

  @override
  String mediaCopyProgress(int percent, String size) {
    return '$percent% de $size';
  }

  @override
  String codeRunTip(String keys) {
    return 'Executar ($keys)';
  }

  @override
  String get codeCopy => 'Copiar código';

  @override
  String get codeClearOutput => 'Limpar saída';

  @override
  String codeShowingFirst(int count) {
    return 'Mostrando as primeiras $count linhas.';
  }

  @override
  String get codeLanguage => 'Linguagem';

  @override
  String get codeOutput => 'Saída';

  @override
  String get codeError => 'Erro';

  @override
  String get codeGroupRunsHere => 'Roda neste dispositivo';

  @override
  String get codeGroupCFamily => 'Família C';

  @override
  String get codeGroupCommon => 'Linguagens comuns';

  @override
  String get codeGroupWeb => 'Páginas web';

  @override
  String get codeGroupMaths => 'Matemática e estatística';

  @override
  String get codeGroupHardware => 'Hardware';

  @override
  String get codeGroupFunctional => 'Funcionais e lógicas';

  @override
  String get codeGroupData => 'Arquivos de dados';

  @override
  String get codeGroupTerminal => 'Terminal';

  @override
  String get codeGroupPlain => 'Simples';

  @override
  String get codeGroupRecent => 'Recentes';

  @override
  String get codeSearch => 'Pesquisar linguagens';

  @override
  String get codeNoMatch => 'Nenhuma linguagem encontrada.';

  @override
  String get codePlainText => 'Texto simples';

  @override
  String get codePseudocode => 'Pseudocódigo';

  @override
  String get codeAssembly => 'Assembly';

  @override
  String get codeRunStartFailed => 'Não foi possível executar este código.';

  @override
  String get codeNothingReadable => 'O código não imprimiu nada legível.';

  @override
  String codeStopped(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Parado após $seconds segundos.',
      one: 'Parado após 1 segundo.',
    );
    return '$_temp0';
  }

  @override
  String codeNoRunner(String language) {
    return '$language não pode ser executado neste dispositivo.';
  }

  @override
  String get codeSqlUnsafe =>
      'O SQL não pode rodar com segurança neste dispositivo, então não foi executado.';

  @override
  String get codeDone => 'Pronto.';

  @override
  String get codeDoneNothingPrinted => 'Pronto. Nada foi impresso.';

  @override
  String codeTablesOnPage(String names) {
    return 'Tabelas nesta página: $names';
  }

  @override
  String get codeNoTablesYet =>
      'Nenhuma ainda. Adicione uma tabela a esta página.';

  @override
  String get codeCantRun => 'Esta cópia do Openote não pode executar código.';

  @override
  String codeOutputCut(int size) {
    return 'Saída cortada em $size KB.';
  }

  @override
  String get boardColTodo => 'A fazer';

  @override
  String get boardColDoing => 'Fazendo';

  @override
  String get boardColDone => 'Feito';

  @override
  String get boardNewColumn => 'Nova coluna';

  @override
  String get boardEditCard => 'Editar cartão';

  @override
  String get boardDeleteCard => 'Excluir cartão';

  @override
  String get boardAddColumn => 'Adicionar uma coluna';

  @override
  String get boardDeleteEmptyColumn => 'Excluir esta coluna vazia';

  @override
  String get mathDoorShapes => 'Estruturas';

  @override
  String get mathDoorOperators => 'Operadores';

  @override
  String get mathDoorCompare => 'Comparar';

  @override
  String get mathDoorCalculus => 'Cálculo';

  @override
  String get mathDoorGreek => 'Grego';

  @override
  String get mathDoorSets => 'Conjuntos';

  @override
  String get mathDoorFunctions => 'Funções';

  @override
  String get mathDoorSubjects => 'Matérias';

  @override
  String get mathTipShapes =>
      'Potências, raízes, parênteses, matrizes e acentos';

  @override
  String get mathTipOperators => 'Mais ou menos, vezes, dividir e mais';

  @override
  String get mathTipCompare => 'Igual, desigualdades e setas';

  @override
  String get mathTipCalculus =>
      'Derivadas, integrais, limites, somas e produtos';

  @override
  String get mathTipGreek => 'Todas as letras gregas';

  @override
  String get mathTipSets =>
      'Pertinência, subconjuntos, conjuntos numéricos e lógica';

  @override
  String get mathTipFunctions => 'sen, cos, log e mais';

  @override
  String get mathTipSubjects => 'Geometria, estatística e ciências';

  @override
  String get mathCatBuild => 'Estruturas';

  @override
  String get mathCatCommon => 'Comuns';

  @override
  String get mathCatSets => 'Conjuntos e lógica';

  @override
  String get mathCatStats => 'Estatística';

  @override
  String get mathCatGeometry => 'Geometria';

  @override
  String get mathCatScience => 'Ciências';

  @override
  String get mathSearchHint => 'Pesquisar, como “diferente” ou “teta”';

  @override
  String mathSearchFirst(String enter) {
    return '$enter escolhe o primeiro resultado';
  }

  @override
  String mathNoButton(String more, String writeLatex) {
    return 'Ainda não há botão para isso. Você pode escrever qualquer coisa em $more ▸ $writeLatex.';
  }

  @override
  String get mathFindSymbol => 'Procurar um símbolo pelo nome';

  @override
  String get mathWriteLatex => 'Escrever LaTeX';

  @override
  String get mathWritingLatex =>
      'Escrevendo LaTeX. Tudo o que os botões não fazem entra aqui.';

  @override
  String get mathBackToButtons => 'Voltar aos botões';

  @override
  String get mathLatexHint =>
      'LaTeX ou matemática simples, como \\sum_(n=1)^oo 1/n^2';

  @override
  String mathTips(String space) {
    return '1/2 vira fração · \\sqrt \\sum \\theta · = e depois $space calcula · Tab vai para a próxima caixa';
  }

  @override
  String get mathButtonsCantShow =>
      'Os botões não conseguem mostrar isto, então fica em LaTeX.';

  @override
  String mathButtonsCantShowBit(String bit) {
    return 'Os botões ainda não conseguem mostrar “$bit”, então fica em LaTeX.';
  }

  @override
  String get mathGraph => 'Gráfico';

  @override
  String get mathGraphTip => 'Desenhar o gráfico desta equação ao lado';

  @override
  String get mathEvaluate => 'Calcular';

  @override
  String get mathEvaluateTip => 'Testar valores nesta equação, ao lado';

  @override
  String get mathDegrees => 'Graus. Clique para radianos.';

  @override
  String get mathRadians => 'Radianos. Clique para graus.';

  @override
  String get mathResetView => 'Redefinir a visualização';

  @override
  String get mathAsDecimal => 'Como decimal';

  @override
  String get mathAsFraction => 'Como fração';

  @override
  String get mathWorkAgain => 'Calcular de novo';

  @override
  String get mathFigures => 'Algarismos';

  @override
  String get mathAuto => 'Auto';

  @override
  String get mathNothingToGraph => 'Ainda não há nada para desenhar.';

  @override
  String get mathNothingToWorkOut => 'Ainda não há nada para calcular.';

  @override
  String get mathCantWorkOutYet =>
      'Isto usa algo que o Openote ainda não sabe calcular.';

  @override
  String get mathOneEquals => 'Use só um sinal de igual.';

  @override
  String get mathVerticalNeedsNumber =>
      'Uma reta vertical precisa de um número, como x = 3.';

  @override
  String get mathXBothSides =>
      'x está dos dois lados, então não dá para desenhar.';

  @override
  String get mathStartWithY => 'Comece com y = para desenhar.';

  @override
  String get mathVerticalNoValue =>
      'Uma reta vertical não tem valor para calcular.';

  @override
  String get mathCantRead => 'Não foi possível ler.';

  @override
  String get mathCantWorkOut => 'Não foi possível calcular.';

  @override
  String get mathOneSide => 'Use só um lado do sinal de igual.';

  @override
  String get mathLogBase => 'Um logaritmo precisa de base maior que 1.';

  @override
  String get mathFactorial =>
      'Um fatorial precisa de um número inteiro, 0 ou maior.';

  @override
  String get mathOneLetterLeft =>
      'Deixe uma letra sozinha à esquerda e depois teste valores.';

  @override
  String get mathTooDeep => 'Parênteses demais uns dentro dos outros.';

  @override
  String get mathEndsEarly => 'Termina cedo demais.';

  @override
  String mathMissing(String mark) {
    return 'Falta $mark.';
  }

  @override
  String mathUnexpected(String text) {
    return 'O Openote não esperava “$text” aqui.';
  }

  @override
  String mathBadNumber(String text) {
    return '“$text” não é um número.';
  }

  @override
  String mathCommaGroup(String number, String whole, String decimal) {
    return '$number é $whole ou $decimal? Escreva o que você quer dizer.';
  }

  @override
  String mathNeedsBrackets(String name) {
    return '$name precisa de parênteses, como $name(a, b).';
  }

  @override
  String mathNeedsNumbers(String name, int count) {
    return '$name precisa de $count números.';
  }

  @override
  String mathUnknownName(String name) {
    return 'O Openote não conhece “$name”.';
  }

  @override
  String get mathEquationGone =>
      'A equação foi excluída, então não há nada para calcular.';

  @override
  String get mathNoValue => 'Sem valor';

  @override
  String get mathNotInEquation => 'Não está nesta equação';

  @override
  String mathEnterValues(String names) {
    return 'Digite $names';
  }

  @override
  String mathCantShowEnv(String name) {
    return 'O Openote ainda não consegue mostrar “$name”. A matemática está salva exatamente como foi escrita.';
  }

  @override
  String mathUnknownCommand(String command) {
    return 'O Openote ainda não conhece $command. A matemática está salva exatamente como foi escrita.';
  }

  @override
  String get mathCantShow =>
      'O Openote ainda não consegue mostrar esta equação. A matemática está salva exatamente como foi escrita.';

  @override
  String get mathPasteUnreadable =>
      'Não foi possível ler essa matemática, então nada mudou. Ela continua na área de transferência.';

  @override
  String get mathActivateToEdit => 'Ative para editar';

  @override
  String get mathEmpty => 'Vazia';

  @override
  String get listSep => ', ';

  @override
  String get mathEmptyEquation => 'Equação vazia. Clique para editar.';

  @override
  String get barStyle => 'Estilo';

  @override
  String get barNormalText => 'Texto normal';

  @override
  String get barClearFormatting => 'Limpar formatação';

  @override
  String get barSubscript => 'Subscrito';

  @override
  String get barSuperscript => 'Sobrescrito';

  @override
  String get barLine => 'Linha divisória';

  @override
  String get drawSize => 'Tamanho';

  @override
  String get mathFind => 'Procurar';

  @override
  String get mathLatex => 'LaTeX';

  @override
  String get mathDegreesName => 'Graus';

  @override
  String get mathRadiansName => 'Radianos';

  @override
  String get drawSelect => 'Selecionar';

  @override
  String get drawText => 'Texto';

  @override
  String get drawPen => 'Caneta';

  @override
  String get drawHighlighter => 'Marca-texto';

  @override
  String get drawEraser => 'Borracha';

  @override
  String get drawLasso => 'Laço';

  @override
  String get pageSnap => 'Encaixe';

  @override
  String get barTag => 'Marcador';

  @override
  String get drawShapes => 'Formas';

  @override
  String get drawAutoShapes => 'Formas auto';

  @override
  String get drawAutoShapesTip =>
      'Ajusta as formas enquanto você desenha. Com isto desligado, fique parado no final de uma forma.';

  @override
  String get menuMakeShapes => 'Converter em formas';

  @override
  String get settingsHoldForShape => 'Ficar parado para uma forma perfeita';

  @override
  String get settingsHoldForShapeHint =>
      'Desenhe uma linha, um retângulo ou um círculo e fique parado no final.';

  @override
  String mathSymbolName(String id) {
    String _temp0 = intl.Intl.selectLogic(
      id,
      {
        'frac': 'fração',
        'power': 'potência',
        'subscript': 'subscrito',
        'subsup': 'potência e subscrito',
        'sqrt': 'raiz quadrada',
        'nthroot': 'raiz enésima',
        'cbrt': 'raiz cúbica',
        'sum': 'soma',
        'int': 'integral',
        'iint': 'integral dupla',
        'oint': 'integral fechada',
        'prod': 'produto',
        'sumin': 'soma de i = 1 a n',
        'suminf': 'soma até o infinito',
        'prodin': 'produto de i = 1 a n',
        'intdx': 'integral definida, com dx',
        'limx0': 'limite quando x tende a 0',
        'limxinf': 'limite quando x tende ao infinito',
        'lim': 'limite',
        'ddx': 'derivada',
        'partial': 'derivada parcial',
        'paren': 'parênteses ajustáveis',
        'abs': 'valor absoluto',
        'floor': 'piso',
        'ceil': 'teto',
        'cases': 'por partes',
        'matrix': 'matriz',
        'determinant': 'determinante',
        'binom': 'combinação',
        'bar': 'barra',
        'hat': 'chapéu',
        'vec': 'seta de vetor',
        'dot': 'ponto',
        'tilde': 'til',
        'prime': 'linha',
        'words': 'palavras',
        'pm': 'mais ou menos',
        'times': 'vezes',
        'div': 'dividido por',
        'cdot': 'vezes',
        'neq': 'diferente',
        'approx': 'aproximadamente igual',
        'leq': 'menor ou igual',
        'geq': 'maior ou igual',
        'lt': 'menor que',
        'gt': 'maior que',
        'percent': 'por cento',
        'degree': 'graus',
        'infty': 'infinito',
        'factorial': 'fatorial',
        'propto': 'proporcional a',
        'ldots': 'e assim por diante',
        'equiv': 'idêntico a',
        'eq': 'igual',
        'cong': 'congruente a',
        'll': 'muito menor que',
        'gg': 'muito maior que',
        'to': 'tende a',
        'gets': 'seta para a esquerda',
        'leftrightarrow': 'nos dois sentidos',
        'implies': 'implica',
        'impliedby': 'é implicado por',
        'iff': 'se e somente se',
        'mapsto': 'leva a',
        'therefore': 'portanto',
        'because': 'porque',
        'in': 'pertence a',
        'notin': 'não pertence a',
        'subset': 'subconjunto de',
        'subseteq': 'subconjunto ou igual',
        'notsubset': 'não é subconjunto de',
        'cup': 'união',
        'cap': 'interseção',
        'emptyset': 'conjunto vazio',
        'setminus': 'menos',
        'naturals': 'números naturais',
        'integers': 'números inteiros',
        'rationals': 'números racionais',
        'reals': 'números reais',
        'complex': 'números complexos',
        'forall': 'para todo',
        'exists': 'existe',
        'lnot': 'não',
        'land': 'e',
        'lor': 'ou',
        'oplus': 'ou exclusivo',
        'mid': 'divide',
        'nmid': 'não divide',
        'xbar': 'média amostral',
        'xhat': 'estimativa',
        'sim': 'tem distribuição',
        'mu': 'média',
        'sigma_sym': 'desvio padrão',
        'variance': 'variância',
        'prob': 'probabilidade',
        'expect': 'valor esperado',
        'given': 'dado',
        'angle': 'ângulo',
        'triangle': 'triângulo',
        'parallel': 'paralela a',
        'perp': 'perpendicular a',
        'similar': 'semelhante a',
        'congruent': 'congruente a',
        'rlharp': 'reação reversível',
        'Delta_sci': 'variação de',
        'rho': 'densidade',
        'lambda_sci': 'comprimento de onda',
        'hbar': 'constante de Planck reduzida',
        'nabla': 'gradiente',
        'fn_arcsin': 'arco seno',
        'fn_arccos': 'arco cosseno',
        'fn_arctan': 'arco tangente',
        'fn_gcd': 'máximo divisor comum',
        'fn_lcm': 'mínimo múltiplo comum',
        'fn_max': 'o maior de',
        'fn_min': 'o menor de',
        'fn_nCr': 'combinações',
        'fn_nPr': 'permutações',
        'fn_logbase': 'logaritmo na base',
        'fn_etox': 'e elevado a',
        'fn_mod': 'resto',
        'fn_dx': 'em relação a x',
        'nless': 'não menor que',
        'ngtr': 'não maior que',
        'nleq': 'não menor ou igual',
        'ngeq': 'não maior ou igual',
        'nsim': 'não semelhante a',
        'ncong': 'não congruente a',
        'nequiv': 'não idêntico a',
        'nparallel': 'não paralela a',
        'nsubseteq': 'não é subconjunto nem igual',
        'nsupset': 'não contém',
        'nsupseteq': 'não contém nem é igual',
        'nexists': 'não existe',
        'nrightarrow': 'não tende a',
        'nimplies': 'não implica',
        'niff': 'não equivalente a',
        'mp': 'menos ou mais',
        'ast': 'operador asterisco',
        'circ': 'composta com',
        'bullet': 'marcador',
        'otimes': 'produto tensorial',
        'odot': 'ponto circulado',
        'surd': 'sinal de raiz',
        'partial_sym': 'parcial',
        'vdots': 'pontos verticais',
        'cdots': 'pontos centrais',
        'ddots': 'pontos diagonais',
        'simeq': 'assintoticamente igual',
        'doteq': 'tende ao limite',
        'models': 'modela',
        'vdash': 'prova',
        'supset': 'contém',
        'supseteq': 'contém ou é igual',
        'subsetneq': 'subconjunto próprio de',
        'ni': 'contém o elemento',
        'varnothing': 'o conjunto vazio',
        'aleph': 'álefe',
        'primes': 'números primos',
        'uparrow': 'seta para cima',
        'downarrow': 'seta para baixo',
        'longrightarrow': 'seta longa',
        'hookrightarrow': 'injeta em',
        'nearrow': 'crescente',
        'searrow': 'decrescente',
        'measuredangle': 'ângulo medido',
        'square_shape': 'quadrado',
        'diamond': 'losango',
        'rightangle': 'ângulo reto',
        'propto_sci': 'proporcional a',
        'ell': 'comprimento',
        'Re': 'parte real',
        'Im': 'parte imaginária',
        'mho': 'espaço amostral',
        'binomial': 'distribuição binomial',
        'normal': 'distribuição normal',
        'other': '',
      },
    );
    return '$_temp0';
  }

  @override
  String get mergeMenu => 'Juntar a outro caderno';

  @override
  String get mergeButton => 'Juntar';

  @override
  String get mergeTitle => 'Juntar cadernos';

  @override
  String get mergeAction => 'Juntar';

  @override
  String get mergeInto => 'Em';

  @override
  String get mergeArrange => 'Organizar';

  @override
  String get mergeNewNotebook => 'Um caderno novo';

  @override
  String get mergeNameHint => 'Nome do caderno novo';

  @override
  String get mergeAsGroups => 'Cada um como grupo';

  @override
  String get mergeAsGroupsLine =>
      'Cada caderno vira um grupo com as suas seções.';

  @override
  String get mergeLoose => 'Como seções soltas';

  @override
  String get mergeLooseLine =>
      'As seções entram diretamente, depois das que já estão lá.';

  @override
  String get mergeIntoThis => 'Vão ser juntados neste';

  @override
  String get mergeWhyImporting => 'Primeiro termine de importá-lo do OneNote';

  @override
  String get mergeWhyReadOnly =>
      'Feito com um Openote mais recente, então não pode ser alterado aqui';

  @override
  String mergeCounts(int sections, int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      sections,
      locale: localeName,
      other: '$sections seções',
      one: '1 seção',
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
          '$names estão numa pasta na nuvem. As seções deles também vão sair deles nos seus outros dispositivos.',
      one:
          '$names está numa pasta na nuvem. As seções dele também vão sair dele nos seus outros dispositivos.',
    );
    return '$_temp0';
  }

  @override
  String mergeToBin(int count, String names, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Depois, $names vão para a lixeira, vazios, por $days dias.',
      one: 'Depois, $names vai para a lixeira, vazio, por $days dias.',
    );
    return '$_temp0';
  }

  @override
  String mergeWorkingTitle(String name) {
    return 'Juntando em $name';
  }

  @override
  String mergeWorkingLine(int done, int total) {
    return 'Seção $done de $total';
  }

  @override
  String get mergeWorkingNote =>
      'Cancelar para depois desta seção. O que já chegou fica.';

  @override
  String mergeDoneLeft(String names) {
    return 'Parou no meio, então o que sobrou em $names fica onde está.';
  }

  @override
  String mergeDoneProblem(String name) {
    return 'Não foi possível mover $name, então a junção parou aí. Isso e tudo o que vinha depois ficam onde estavam.';
  }

  @override
  String get mergeCancelledNothing => 'Parou antes de mover qualquer coisa.';

  @override
  String get mergeFailedTitle => 'Nada foi juntado';

  @override
  String mergeUnreadable(String notebook, String page) {
    return 'Não é possível ler uma imagem ou um arquivo em $notebook ▸ $page, então nada foi movido.';
  }

  @override
  String mergeUnreadableHint(String notebook) {
    return 'Abra essa página para ver qual é, ou desmarque $notebook e junte os outros.';
  }

  @override
  String get mergeOpenPage => 'Abrir a página';

  @override
  String mergeNoRoom(String size) {
    return 'Não há espaço suficiente neste dispositivo, então nada foi movido. A junção precisa de cerca de $size livres.';
  }

  @override
  String get mergeCannotMeasure =>
      'O Openote não conseguiu verificar quanto espaço resta neste dispositivo, então nada foi movido.';

  @override
  String mergeImportingRefusal(String notebook) {
    return '$notebook ainda está vindo do OneNote, então nada foi movido.';
  }

  @override
  String mergeReadOnlyRefusal(String notebook) {
    return '$notebook foi feito com um Openote mais recente e não pode ser alterado aqui, então nada foi movido.';
  }

  @override
  String get oneNoteImport => 'Importar';

  @override
  String get oneNoteSelectAll => 'Selecionar tudo';

  @override
  String get oneNoteClearAll => 'Limpar seleção';

  @override
  String get oneNoteBringAs => 'Importar como';

  @override
  String get oneNoteSeparate => 'Cadernos separados';

  @override
  String get oneNoteSeparateLine =>
      'Um caderno do Openote para cada um, como no OneNote.';

  @override
  String get oneNoteAsOne => 'Um só caderno';

  @override
  String get oneNoteAsOneLine => 'Cada um vira um grupo num caderno novo.';

  @override
  String oneNoteNotMerged(String name) {
    return '$name não terminou, então nada foi juntado. O que chegou está, por enquanto, em cadernos separados.';
  }

  @override
  String oneNoteQueueStopped(String name) {
    return '$name não terminou, então os seguintes não foram iniciados.';
  }

  @override
  String get oneNoteMergeFailed =>
      'Os cadernos chegaram, mas não puderam ser juntados. Por enquanto são cadernos separados.';

  @override
  String importQueueTitle(int index, int total, String name) {
    return 'Caderno $index de $total: $name';
  }

  @override
  String mergeToast(String target) {
    return 'Juntado em $target.';
  }

  @override
  String mergeAlreadyMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count imagens já estavam faltando antes e continuam faltando.',
      one: 'Uma imagem já estava faltando antes e continua faltando.',
    );
    return '$_temp0';
  }

  @override
  String mergeWouldHide(String notebook) {
    return 'Uma parte de $notebook está num lugar que a barra lateral não consegue mostrar, então nada foi movido.';
  }

  @override
  String get mergeWouldHideAfter =>
      'Uma parte teria ficado onde a barra lateral não consegue mostrá-la, então a junção foi desfeita. Nada mudou.';

  @override
  String mergeChangedCopy(String page, String notebook) {
    return 'Há uma cópia anterior de “$page” na lixeira de $notebook, com alterações que esta junção substituiria, então nada foi movido.';
  }

  @override
  String mergeChangedCopyHint(String notebook) {
    return 'Abra a lixeira de $notebook, restaure essa cópia ou apague-a e depois junte de novo.';
  }

  @override
  String navMoveChangedCopy(String name, String notebook) {
    return 'Uma cópia anterior de “$name” na lixeira de $notebook tem alterações, então nada foi movido. Primeiro restaure essa cópia ou apague-a lá.';
  }

  @override
  String get nbmOneNote => 'OneNote';

  @override
  String get nbOneNoteFileType => 'Caderno ou seção do OneNote';

  @override
  String get nbmRestoreBackup => 'Restaurar um backup';

  @override
  String get backupPickNotebook => 'Qual caderno?';

  @override
  String get backupNone => 'Ainda não há backups neste dispositivo.';

  @override
  String backupRestoreTitle(String name) {
    return 'Restaurar “$name”';
  }

  @override
  String get backupRestoreNote => 'Volta como um caderno novo. Nada mais muda.';

  @override
  String get oneNoteSignInNote =>
      'Contas escolares e de trabalho costumam precisar primeiro da autorização da equipe de TI.';

  @override
  String get twoVersionsStatus => 'Escolher uma versão';

  @override
  String get twoVersionsTitle => 'Escolha o que manter';

  @override
  String get twoVersionsBody =>
      'Dois dispositivos alteraram estas caixas ao mesmo tempo e as alterações não podem ser juntas. Escolha o que manter em cada uma.';

  @override
  String twoVersionsOnPage(String page) {
    return 'Em “$page”';
  }

  @override
  String get twoVersionsKeepBoth => 'Manter ambas';

  @override
  String get twoVersionsKeepBothLine =>
      'A outra versão é adicionada ao lado, como uma segunda caixa.';

  @override
  String get twoVersionsCurrent => 'Esta versão';

  @override
  String get twoVersionsOther => 'A outra versão';

  @override
  String get twoVersionsRemoved => 'Apagado nesta versão.';

  @override
  String get twoVersionsDrawing => 'Desenho';

  @override
  String get twoVersionsBox => 'Caixa';

  @override
  String get twoVersionsKeep => 'Manter';

  @override
  String get twoVersionsLater => 'Mais tarde';

  @override
  String get keptDeletedBox =>
      'Uma caixa apagada noutro dispositivo foi mantida';

  @override
  String navBinItemKept(String kind) {
    return '$kind · mantido porque foi alterado depois de ser apagado';
  }

  @override
  String get serverSettingsTip => 'Configurações do servidor';

  @override
  String get serverOtherServer => 'Outro servidor';

  @override
  String get serverCodeFrom => 'De que servidor é o código?';

  @override
  String get serverProposalsHeading => 'Aguardando outro administrador';

  @override
  String serverProposalBy(String name) {
    return 'Pedido por $name';
  }

  @override
  String get serverProposalAgree => 'Concordar';

  @override
  String get serverProposalWithdraw => 'Retirar';

  @override
  String get serverProposalSent =>
      'Aguardando a aprovação de outro administrador.';

  @override
  String get serverHeading => 'Servidor';

  @override
  String get serverJoinTitle => 'Entrar com um código ou link';

  @override
  String get serverAddress => 'Endereço do servidor';

  @override
  String get serverCode => 'Código de entrada';

  @override
  String get serverCodeBadLetters =>
      'Os códigos nunca usam I, L, O, 0 ou 1. Verifique o código.';

  @override
  String get serverCodeTooLong => 'Um código tem 7 dígitos. Este tem mais.';

  @override
  String serverJoinNamed(String name) {
    return 'Entrar em “$name”';
  }

  @override
  String get serverYourName => 'Seu nome';

  @override
  String get serverOwnNotebookHint =>
      'O caderno é seu? Num dispositivo que já o tenha, escolha Adicionar dispositivo.';

  @override
  String get serverMemberId => 'Número de membro';

  @override
  String get serverEmail => 'E-mail';

  @override
  String serverAskNote(String who, String org) {
    return '$who vai receber um pedido para deixar você entrar. As notas daqui ficam no servidor de $org.';
  }

  @override
  String serverAskNoteAdmin(String org) {
    return 'Alguém de $org vai receber um pedido para deixar você entrar. As notas daqui ficam no servidor deles.';
  }

  @override
  String serverKeptOn(String org) {
    return 'As notas daqui ficam no servidor de $org.';
  }

  @override
  String get serverAsk => 'Pedir para entrar';

  @override
  String get serverJoinButton => 'Entrar';

  @override
  String serverWaitingFor(String who) {
    return 'Aguardando $who';
  }

  @override
  String get serverWaiting => 'Aguardando resposta';

  @override
  String serverAskedAt(String what, String time) {
    return 'Pediu para entrar em “$what” às $time.';
  }

  @override
  String get serverWaitingBody =>
      'Você pode fechar isto e continuar trabalhando. O Openote avisa quando você entrar, e os cadernos vão aparecer na barra lateral.';

  @override
  String get serverWithdraw => 'Retirar pedido';

  @override
  String serverJoined(String name) {
    return 'Entrou em “$name”';
  }

  @override
  String serverDeclined(String name) {
    return 'Seu pedido para entrar em “$name” foi recusado.';
  }

  @override
  String serverExpired(String name) {
    return 'Seu pedido para entrar em “$name” expirou. Peça de novo com o código.';
  }

  @override
  String get serverErrAddress =>
      'Isso não é um endereço de servidor. Verifique-o e tente de novo.';

  @override
  String get serverErrCode =>
      'Um código tem 7 dígitos. Verifique-o e tente de novo.';

  @override
  String get serverTryAgain => 'Tentar novamente';

  @override
  String get serverErrOffline =>
      'O Openote não conseguiu acessar o servidor. Verifique o endereço e sua conexão.';

  @override
  String get serverErrUnknownCode =>
      'Este servidor não conhece esse código. Confirme com quem o passou para você.';

  @override
  String get serverErrClosed =>
      'Esse código não pode ser usado agora. Peça um novo.';

  @override
  String get serverErrMemberId =>
      'Esse número de membro não parece correto. Verifique-o e tente de novo.';

  @override
  String get serverErrTaken =>
      'Alguém já entrou com esse número de membro. Pergunte ao responsável da sua equipe.';

  @override
  String get serverErrAlready =>
      'Este dispositivo já entrou. Os cadernos estão na barra lateral.';

  @override
  String get serverErrNoKeyStore =>
      'Este dispositivo não conseguiu guardar a chave de acesso com segurança, então não pode entrar.';

  @override
  String get serverErrUpdate =>
      'Atualize o Openote para entrar neste servidor.';

  @override
  String get serverErrWrongServer =>
      'Este endereço agora pertence a outra organização, então o Openote não vai usá-lo.';

  @override
  String get serverErrBusy =>
      'O servidor está ocupado. Tente de novo daqui a um minuto.';

  @override
  String get serverErrGeneric => 'Algo deu errado no servidor. Tente de novo.';

  @override
  String serverOn(String org) {
    return 'Em “$org”';
  }

  @override
  String get serverCanView => 'Pode ver';

  @override
  String get serverCanManage => 'Pode editar e compartilhar';

  @override
  String get shareAlsoManage => 'Também pode compartilhar, renomear e apagar';

  @override
  String get serverCanEdit => 'Pode editar';

  @override
  String get serverConnecting => 'Conectando';

  @override
  String get serverNotConnected =>
      'Sem conexão. As alterações ficam aqui e são enviadas depois.';

  @override
  String get serverUpdate => 'Atualize o Openote para continuar sincronizando';

  @override
  String serverNotSending(String why) {
    return 'Não está enviando. $why';
  }

  @override
  String get serverWhyTakenOver =>
      'Outra cópia do Openote está usando o lugar deste dispositivo no servidor.';

  @override
  String get serverWhyMovedHere =>
      'Este caderno foi movido para cá de uma pasta na nuvem. Este dispositivo pode lê-lo aqui, e as edições anteriores dele ficam naquela pasta.';

  @override
  String get serverWhyOtherId => 'Este dispositivo mudou desde que entrou.';

  @override
  String get serverWhyFull =>
      'O limite de armazenamento do servidor foi atingido. As alterações ficam aqui.';

  @override
  String serverFileHeld(String page) {
    return 'Um arquivo em “$page” é grande demais para o espaço no servidor. Ele fica neste dispositivo e todo o resto sincroniza.';
  }

  @override
  String get serverWhyNoAccess =>
      'Você não tem mais acesso a este caderno. O que está neste dispositivo fica aqui.';

  @override
  String get serverWhyMoved =>
      'O servidor mudou. Entre de novo com um código novo.';

  @override
  String get serverWhyNoKey =>
      'Falta a chave de acesso neste dispositivo. Entre de novo com um código.';

  @override
  String get readOnlyViewOnly =>
      'Você pode ver este caderno, mas não alterá-lo.';

  @override
  String get readOnlyOther => 'Este caderno não pode ser alterado agora.';

  @override
  String get serverMoveButton => 'Mover para o meu servidor';

  @override
  String serverMoveTitle(String name) {
    return 'Mover “$name” para seu servidor?';
  }

  @override
  String serverMoveBody(String org) {
    return 'Vai sincronizar através de “$org”. Também fica neste dispositivo e nada é apagado.';
  }

  @override
  String serverMoveLeaves(String folder) {
    return 'Neste dispositivo ele deixa de sincronizar por $folder. Quem mais o usa por lá, incluindo seus outros dispositivos, vai precisar que você compartilhe o acesso de novo. A cópia em $folder fica como está.';
  }

  @override
  String get serverMoveConfirm => 'Mover';

  @override
  String serverMoved(String name) {
    return '“$name” foi movido para seu servidor';
  }

  @override
  String get serverMoveFailed =>
      'O caderno não foi movido, e nada mudou neste dispositivo.';

  @override
  String get shareButton => 'Compartilhar';

  @override
  String shareTitle(String name) {
    return 'Compartilhar “$name”';
  }

  @override
  String get shareAskEach => 'Você deixa cada pessoa entrar';

  @override
  String get shareMakeCode => 'Criar código';

  @override
  String get shareNewCode => 'Novo código';

  @override
  String get shareLetInWithoutAsking => 'Deixar entrar sem perguntar';

  @override
  String get shareNewCodeTip =>
      'Cria um novo código. O antigo deixa de funcionar';

  @override
  String shareCopyLinkText(String name, String link, String code) {
    return 'Entre em “$name” no Openote: $link Ou digite o código $code.';
  }

  @override
  String get shareCopied => 'Código e endereço do servidor copiados';

  @override
  String get shareLinkCopied => 'Link copiado';

  @override
  String get shareWaiting => 'Aguardando';

  @override
  String shareAskedView(String time) {
    return 'Pediu para ver · $time';
  }

  @override
  String shareAskedEdit(String time) {
    return 'Pediu para editar · $time';
  }

  @override
  String get shareLetIn => 'Deixar entrar';

  @override
  String get shareDecline => 'Recusar';

  @override
  String joinAskTitle(String name, String notebook) {
    return '$name pediu para entrar em “$notebook”';
  }

  @override
  String joinAskLetInDone(String name) {
    return 'Deixou $name entrar';
  }

  @override
  String get joinAskFailed =>
      'Não foi possível acessar o servidor. Tente de novo ou responda em Compartilhar.';

  @override
  String get joinAskNotNow => 'Agora não';

  @override
  String get sharePeople => 'Pessoas';

  @override
  String get shareOwner => 'Proprietário';

  @override
  String get shareRemove => 'Remover';

  @override
  String get shareAskFirstTitle => 'Perguntar antes de deixar entrar alguém?';

  @override
  String shareAskFirstBody(String name) {
    return 'Quem tem o código entra sem pedir, então $name poderia entrar de novo com ele. Se você preferir decidir antes, o código muda e é você quem deixa cada pessoa entrar.';
  }

  @override
  String get shareAskFirst => 'Me perguntar antes';

  @override
  String get shareStop => 'Parar de compartilhar';

  @override
  String shareStopTitle(String name) {
    return 'Parar de compartilhar “$name”?';
  }

  @override
  String get shareStopBody =>
      'Todos menos você o perdem agora e os dois códigos deixam de funcionar. O que está nos dispositivos deles fica lá.';

  @override
  String serverShareAskNote(String who) {
    return '$who vai receber o pedido para deixar você entrar. O caderno fica no servidor dessa pessoa.';
  }

  @override
  String get serverShareKeptOn => 'O caderno fica no servidor do proprietário.';

  @override
  String get serverSetupTitle => 'Configurar um servidor';

  @override
  String get serverSetupBody =>
      'Digite o endereço do seu novo servidor e o código de configuração que ele mostrou.';

  @override
  String get serverSetupCode => 'Código de configuração';

  @override
  String get serverSetupAbout => 'Sobre seu servidor';

  @override
  String get serverKindPersonal => 'Pessoal';

  @override
  String get serverKindPersonalHint =>
      'Seus cadernos em todos os seus dispositivos, e as pessoas com quem você os compartilha';

  @override
  String get serverKindOrganisation => 'Organização';

  @override
  String get serverKindOrganisationHint =>
      'Equipes e as pessoas delas. Uma escola, uma empresa, um clube';

  @override
  String get serverSetupAutoUpdate => 'Atualizar o servidor automaticamente';

  @override
  String get serverSetupName => 'Nome do servidor';

  @override
  String get serverSetupNameHelp => 'O que as pessoas veem ao entrar';

  @override
  String get serverRecoveryTitle => 'Seu código de recuperação';

  @override
  String get serverRecoveryBody =>
      'Se você perder todos os dispositivos, este código é a única forma de voltar. Guarde-o num lugar seguro, longe deste dispositivo.';

  @override
  String get serverRecoverySaved => 'Já o guardei';

  @override
  String get serverSetupFinish => 'Configurar';

  @override
  String serverSetupDone(String name) {
    return '“$name” está pronto';
  }

  @override
  String get serverErrSetupCode =>
      'Esse código de configuração não está certo. Verifique-o e tente de novo.';

  @override
  String get serverErrAlreadySetUp =>
      'Este servidor já está configurado. Entre nele com um código.';

  @override
  String get settingsServers => 'Servidores';

  @override
  String get settingsServersHint =>
      'Os servidores em que este dispositivo entrou';

  @override
  String serversJoinedAs(String name) {
    return 'Entrou como $name';
  }

  @override
  String get serversAddDevice => 'Adicionar dispositivo';

  @override
  String get serversForget => 'Esquecer';

  @override
  String serversForgetTitle(String name) {
    return 'Esquecer “$name” neste dispositivo?';
  }

  @override
  String get serversForgetBody =>
      'Este dispositivo sai do servidor. Os cadernos ficam neste dispositivo como cadernos comuns, e nada é apagado. Para sincronizá-los de novo, entre com um código novo.';

  @override
  String serversForgotten(String name) {
    return '“$name” esquecido. Os cadernos continuam aqui.';
  }

  @override
  String get serversForgetOld => 'Esquecer o servidor antigo';

  @override
  String get addDeviceBody =>
      'No novo dispositivo, escolha Adicionar caderno, depois Entrar com um código ou link, e digite isto. Ele passa a ser você, com tudo o que você pode fazer agora, incluindo administrar. Os cadernos que você criou vêm junto.';

  @override
  String get addDeviceExpiry => 'Funciona uma vez, durante 15 minutos.';

  @override
  String addDeviceReplaces(String device) {
    return 'Você está no limite de dispositivos, então “$device” vai sair quando o novo entrar.';
  }

  @override
  String serverConnectedTo(String org) {
    return 'Conectado a “$org”';
  }

  @override
  String serverSyncsWhenOpen(String org) {
    return 'Sincroniza com “$org” quando está aberto';
  }

  @override
  String get serverReadyOrg =>
      'Este dispositivo entrou como primeiro administrador.';

  @override
  String get serverReadyOpen => 'Abrir cadernos';

  @override
  String get serverWhereBody =>
      'Um servidor mantém seus cadernos atualizados em todos os seus dispositivos enquanto você escreve, e permite compartilhá-los com outras pessoas. Você configura uma vez só.';

  @override
  String get serverWhereCloudflareHint =>
      'Você precisa de uma conta do Cloudflare';

  @override
  String get serverWhereOwn => 'Um servidor que já tenho';

  @override
  String get serverWhereOwnHint => 'Tem o endereço e o código de configuração';

  @override
  String get serverWhereNote =>
      'Quem administra o servidor pode ler o que está guardado nele, como em qualquer unidade compartilhada.';

  @override
  String get cfConnectTitle => 'Conectar sua conta da Cloudflare';

  @override
  String get cfKey => 'Token de API';

  @override
  String cfKeyWorks(String name) {
    return 'Funciona com a conta “$name”';
  }

  @override
  String get cfAccount => 'Conta';

  @override
  String get cfFree =>
      'O plano e os limites do Cloudflare valem para este servidor. No plano gratuito, passar de um limite diário o pausa até o dia seguinte.';

  @override
  String get cfWorkingTitle => 'Configurando seu servidor';

  @override
  String get cfStepName => 'Confirmado que o nome está livre';

  @override
  String cfStepUpload(String version) {
    return 'Openote Server $version enviado';
  }

  @override
  String get cfStepAddress => 'Endereço web ativado';

  @override
  String get cfStepReady => 'O servidor responde';

  @override
  String get cfWorkingNote => 'Cerca de um minuto.';

  @override
  String get cfTryAgain => 'Tentar novamente';

  @override
  String get cfErrNoAccount =>
      'Este login na Cloudflare não alcança nenhuma conta. Saia e entre com outra.';

  @override
  String get cfErrNotReady =>
      'O servidor não respondeu a tempo. Tente de novo daqui a um minuto.';

  @override
  String get cfErrOffline =>
      'O Openote não conseguiu acessar a Cloudflare. Verifique sua conexão e tente de novo.';

  @override
  String get cfErrRefused =>
      'A Cloudflare recusou esse passo. Tente de novo ou verifique a conta na Cloudflare.';

  @override
  String get teamMaterial => 'Material da equipe';

  @override
  String get teamMyWork => 'Meu trabalho';

  @override
  String get teamShared => 'Compartilhado';

  @override
  String get teamMembers => 'Membros';

  @override
  String get teamGroups => 'Grupos';

  @override
  String get teamFind => 'Procurar';

  @override
  String teamWaitingFor(String name) {
    return 'Aguardando $name';
  }

  @override
  String get teamWaiting => 'Aguardando para entrar';

  @override
  String get teamEnded => 'Encerrada. Você ainda pode lê-la.';

  @override
  String get teamViewOnly =>
      'Você pode vê-lo. Só um responsável pode alterá-lo.';

  @override
  String get teamMenu => 'Menu da equipe';

  @override
  String get teamFoldAll => 'Recolher tudo';

  @override
  String get teamPrevMember => 'Membro anterior, mesma página';

  @override
  String get teamNextMember => 'Membro seguinte, mesma página';

  @override
  String teamMemberOf(int n, int total) {
    return '$n de $total';
  }

  @override
  String get serversEmptyTitle => 'Ainda não há servidores';

  @override
  String get serversEmptyBody =>
      'Um servidor mantém seus cadernos sincronizados em todos os seus dispositivos e permite compartilhá-los. Configure o seu, ou entre em um com um código.';

  @override
  String get serversConnected => 'Conectado';

  @override
  String get serversWhenOpen =>
      'Sincroniza quando um dos cadernos dele está aberto';

  @override
  String get serverReadyJoined => 'Este dispositivo já entrou.';

  @override
  String get serverReadyMoveTitle => 'Adicionar um caderno';

  @override
  String get serverReadyMoveBody =>
      'Abra os detalhes de um caderno e escolha Mover para o meu servidor.';

  @override
  String get serverReadyDeviceTitle => 'Adicionar outro dispositivo';

  @override
  String get serverReadyDeviceBody =>
      'O outro dispositivo recebe um código que funciona uma vez. Não é preciso aprovação.';

  @override
  String get serverUpdatesButton => 'Atualizações';

  @override
  String get serverUpdatesTitle => 'Atualizações do servidor';

  @override
  String serverUpdatesVersion(String version) {
    return 'Este servidor usa a versão $version.';
  }

  @override
  String get serverUpdatesUpToDate => 'Está atualizado.';

  @override
  String serverUpdatesReady(String version) {
    return 'A versão $version está pronta para instalar.';
  }

  @override
  String serverUpdatesReleased(String date, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'há $days dias',
      one: 'ontem',
      zero: 'hoje',
    );
    return 'Publicada em $date ($_temp0)';
  }

  @override
  String get serverBackupsHeading => 'Backups';

  @override
  String get serverBackupsTitle => 'Backups do servidor';

  @override
  String serverBackupNightly(String time) {
    return 'Todas as noites às $time';
  }

  @override
  String serverBackupKept(int keep) {
    String _temp0 = intl.Intl.pluralLogic(
      keep,
      locale: localeName,
      other: 'Guarda as últimas $keep noites',
      one: 'Guarda a última noite',
    );
    return '$_temp0';
  }

  @override
  String serverBackupWorked(String when, String size) {
    return 'Último backup concluído: $when, $size';
  }

  @override
  String serverBackupFailed(String when) {
    return 'O último backup não terminou ($when)';
  }

  @override
  String get serverBackupNone => 'Nenhum backup foi feito ainda';

  @override
  String get serverBackupNow => 'Fazer backup agora';

  @override
  String get serverBackupKeyTitle => 'Guarde a chave dos backups';

  @override
  String get serverBackupKeyBody =>
      'Os backups são bloqueados com esta chave, então uma pasta de backups copiada não pode ser lida sozinha. Você vai precisar dela para restaurar. O Openote não pode mostrá-la de novo.';

  @override
  String get serverBackupKeyWarn =>
      'Guarde-a fora deste servidor. Sem ela, os backups não podem ser restaurados.';

  @override
  String get serverBackupKeySaved => 'Guardei a chave';

  @override
  String get serverBackupKeyRow => 'Chave dos backups';

  @override
  String serverBackupKeySet(String date) {
    return 'Criada em $date. Necessária para restaurar';
  }

  @override
  String get serverBackupKeyNone => 'Os backups ainda não estão bloqueados';

  @override
  String get serverBackupKeyMake => 'Criar uma chave';

  @override
  String get serverBackupKeyNew => 'Criar uma nova chave';

  @override
  String get serverArchiveHeading => 'Cópia completa';

  @override
  String get serverArchiveBody =>
      'Um arquivo bloqueado com tudo o que está neste servidor, para configurar um novo. Salve um de vez em quando, antes de precisar.';

  @override
  String get serverArchiveSave => 'Salvar uma cópia completa';

  @override
  String get serverArchiveSaving =>
      'Salvando a cópia completa. Deixe esta janela aberta.';

  @override
  String get serverArchiveSaved => 'Cópia completa salva';

  @override
  String get serverArchiveKeyTitle => 'Guarde a chave da cópia completa';

  @override
  String get serverArchiveKeyBody =>
      'A cópia completa é bloqueada com esta chave. Quem tiver o arquivo e esta chave pode ler tudo, e sem a chave ninguém pode. O Openote não pode mostrá-la de novo.';

  @override
  String get serverArchiveKeyWarn =>
      'Guarde-a separada do arquivo. Sem ela, a cópia completa não pode ser aberta.';

  @override
  String get serverRestoreRow => 'Tem uma cópia completa de outro servidor?';

  @override
  String get serverRestoreRowBody =>
      'Traga todos e tudo para este servidor em vez de começar vazio.';

  @override
  String get serverRestoreButton => 'Restaurar';

  @override
  String get serverRestoreTitle => 'Restaurar de uma cópia completa';

  @override
  String get serverRestoreBody =>
      'Este servidor é novo e está vazio, então nada é substituído. Escolha o arquivo da cópia completa e digite a chave mostrada quando ele foi salvo.';

  @override
  String get serverRestoreCheckPeople =>
      'As pessoas e os dispositivos que você removeu depois que este arquivo foi salvo podem ter acesso outra vez. Confira Pessoas.';

  @override
  String get serverRestoreChoose => 'Escolher cópia';

  @override
  String get serverRestoreKey => 'Chave da cópia completa';

  @override
  String get serverRestoreWorking => 'Restaurando. Deixe esta janela aberta.';

  @override
  String serverRestoreDone(String name) {
    return '$name está de volta. As pessoas entram de novo nos dispositivos que já usam. Se este servidor tiver um endereço novo, um administrador entra primeiro com o código de recuperação, e depois todos entram com um código novo.';
  }

  @override
  String get serverArchiveErrKey => 'Essa chave não abre esta cópia.';

  @override
  String get serverArchiveErrDamaged =>
      'Esta cópia está danificada ou é de um Openote mais recente. Atualize este servidor e tente de novo.';

  @override
  String get serverArchiveErrShort =>
      'Esta cópia termina cedo demais. Escolha o arquivo inteiro.';

  @override
  String get serverBackupRestoreTitle => 'Restaurar um backup';

  @override
  String get serverBackupRestoreBody =>
      'Isto substitui tudo neste servidor pelo backup escolhido: pessoas, cadernos e arquivos. O que mudou desde então some do servidor, e os dispositivos enviam as próprias cópias de novo. O que está aqui agora fica guardado à parte no disco do servidor, não é apagado.';

  @override
  String get serverBackupRestoreKey => 'Chave dos backups';

  @override
  String serverBackupRestoreType(String name) {
    return 'Digite $name para confirmar';
  }

  @override
  String get serverBackupRestoreStarted =>
      'Restaurando. O servidor reinicia em instantes. Depois, entre de novo se for pedido.';

  @override
  String get serverBackupRestoreManual =>
      'O backup está pronto. Reinicie o servidor para concluir a restauração.';

  @override
  String get serverBackupRestoreErrName =>
      'Esse backup não pode ser usado. Escolha outro.';

  @override
  String get serverBackupRestoreErrKey => 'Essa chave não abre este backup.';

  @override
  String get serverBackupRunning => 'Fazendo backup…';

  @override
  String get serverBackupOpening =>
      'Abrindo um backup para restaurar. O servidor reinicia quando estiver pronto…';

  @override
  String get serverBackupRestoreFailed =>
      'A última restauração não funcionou. Nada mudou no servidor.';

  @override
  String get serverBackupBad => 'danificado';

  @override
  String get serverBackupLocked => 'bloqueado';

  @override
  String get serverBackupCheckedTip =>
      'Aberto e verificado depois de feito. A chave dos backups não é testada aqui.';

  @override
  String get serverBackupChecked => 'Aberto e verificado';

  @override
  String get serverBackupCheckFailed =>
      'Aberto depois de feito, e foi encontrado um problema. Faça outro backup agora.';

  @override
  String get serversChangeAddress => 'Alterar endereço';

  @override
  String get serverAddressBody =>
      'Use isto quando o servidor tiver mudado de lugar. O Openote confere se o novo endereço tem esta mesma organização antes de enviar qualquer coisa. O que ainda não foi enviado fica neste dispositivo e é enviado quando houver conexão.';

  @override
  String get serverAddressField => 'Novo endereço';

  @override
  String get serverAddressRun => 'Alterar';

  @override
  String get serverAddressDone => 'Usando o novo endereço';

  @override
  String get serverErrNoServerKey =>
      'Este dispositivo ainda não conhece a chave deste servidor, então não consegue saber se o novo endereço é o mesmo servidor. Entre de novo com um código novo.';

  @override
  String get serverErrUnknownDevice =>
      'O servidor nesse endereço não conhece este dispositivo. Entre de novo com um código novo.';

  @override
  String get serverRollbackHeading => 'Voltar no tempo';

  @override
  String serverRollbackBody(int days) {
    return 'A Cloudflare guarda o histórico deste servidor por $days dias. Você pode deixar tudo como estava num momento anterior.';
  }

  @override
  String serverRollbackLast(String when, String who) {
    return 'Voltou pela última vez para $when, a pedido de $who.';
  }

  @override
  String serverRollbackKept(String until) {
    return 'O estado anterior fica guardado até $until. Só o código de configuração da conta de hospedagem e o código de recuperação podem trazê-lo de volta, não quem entrou aqui.';
  }

  @override
  String get serverRollbackButton => 'Voltar no tempo';

  @override
  String get serverRollbackTitle => 'Voltar a um momento anterior';

  @override
  String get serverRollbackWarn =>
      'Tudo neste servidor, pessoas, dispositivos, cadernos e configurações, volta a ser como era no momento escolhido. O que foi escrito desde então sai do servidor, e os dispositivos enviam as próprias cópias de novo. O estado de agora fica guardado à parte por 30 dias, fora do alcance de quem entrou.';

  @override
  String get serverRollbackDay => 'Dia';

  @override
  String serverRollbackAt(String when) {
    return 'Voltar a $when';
  }

  @override
  String get serverRollbackTime => 'Hora';

  @override
  String get serverRollbackStarted =>
      'Voltando. O servidor se recupera em instantes. Entre de novo se for pedido.';

  @override
  String get serverRollbackErr =>
      'Esse momento não pode ser usado. Escolha outro.';

  @override
  String get serverArchiveAutoBody =>
      'Ou guarde uma cópia numa pasta deste dispositivo, mais ou menos uma por dia enquanto o Openote estiver aberto.';

  @override
  String get serverArchiveAutoTip =>
      'Se o Google Drive, o OneDrive ou o SharePoint sincronizar a pasta, as cópias ficam também fora deste dispositivo';

  @override
  String serverArchiveAutoOn(String folder) {
    return 'Salvando uma cópia mais ou menos uma vez por dia em $folder.';
  }

  @override
  String serverArchiveAutoLast(String when) {
    return 'Última cópia $when.';
  }

  @override
  String get serverArchiveAutoNone => 'Nenhuma cópia salva ainda.';

  @override
  String get serverArchiveAutoProblem =>
      'A última tentativa não funcionou. Verifique se a pasta ainda existe e se o servidor está acessível.';

  @override
  String get serverArchiveAutoStart => 'Guardar cópias numa pasta';

  @override
  String get serverArchiveAutoStop => 'Parar';

  @override
  String get serverArchiveAutoKeyBody =>
      'Cada cópia salva na pasta é bloqueada com esta chave. Guarde-a num lugar seguro que não seja este dispositivo: sem ela, nenhuma cópia pode ser aberta. Este dispositivo também a guarda, só para poder fazer cada nova cópia.';

  @override
  String get serverOffsiteBody =>
      'Ou faça o servidor enviar todos os dias uma cópia para outro local.';

  @override
  String get serverOffsiteHow =>
      'Cada cópia é bloqueada. Para restaurar uma, escolha todas as páginas numeradas dela ao configurar um servidor novo.';

  @override
  String get serverOffsiteS3Hint => 'Amazon S3, Cloudflare R2, Backblaze B2';

  @override
  String get serverOffsiteDavHint => 'Nextcloud e outros';

  @override
  String get serverOffsiteButton => 'Copiar para outro local';

  @override
  String get serverOffsiteKindS3 => 'Compatível com S3';

  @override
  String get serverOffsiteKindDav => 'WebDAV';

  @override
  String get serverOffsiteAddress => 'Endereço';

  @override
  String get serverOffsiteBucket => 'Bucket';

  @override
  String get serverOffsiteRegion => 'Região (opcional)';

  @override
  String get serverOffsiteFolder => 'Pasta (opcional)';

  @override
  String get serverOffsiteUser => 'Chave de acesso ou nome de usuário';

  @override
  String get serverOffsiteSecret => 'Chave secreta ou senha';

  @override
  String get serverOffsiteSave => 'Salvar e testar';

  @override
  String serverOffsiteWhere(String where) {
    return 'Copiando para $where.';
  }

  @override
  String serverOffsiteFailed(String when) {
    return 'A cópia de $when não funcionou. O servidor tenta de novo mais tarde.';
  }

  @override
  String get serverOffsiteRunning => 'Copiando agora.';

  @override
  String get serverOffsiteNone => 'Ainda nada foi copiado.';

  @override
  String get serverOffsiteNow => 'Copiar agora';

  @override
  String get serverOffsiteKeyBody =>
      'Cada cópia que o servidor salva é bloqueada com esta chave. Guarde-a num lugar seguro que não seja este servidor: sem ela, nenhuma cópia pode ser aberta. O servidor também a guarda, só para bloquear cada cópia.';

  @override
  String get serverOffsiteErrUrl =>
      'Esse endereço não pode ser usado. Ele precisa começar com https e não pode estar numa rede privada.';

  @override
  String get serverOffsiteErrReach =>
      'Não funcionou. Verifique o endereço, o usuário e a senha.';

  @override
  String get serverOffsiteErrField => 'Verifique os dados e tente de novo.';

  @override
  String serverUpdatesInstalling(String version) {
    return 'Instalando a versão $version. Os cadernos se reconectam sozinhos quando terminar.';
  }

  @override
  String serverUpdatesFailed(String version) {
    return 'A última atualização não foi instalada, então o servidor ficou na versão $version. Você pode tentar de novo.';
  }

  @override
  String get serverUpdatesSetUpAgain =>
      'Este servidor foi configurado antes de os servidores poderem se atualizar sozinhos. Use Configurar um servidor mais uma vez com a mesma conta da Cloudflare. Os cadernos e as pessoas ficam.';

  @override
  String get serverUpdatesCannot =>
      'Este servidor não pode se atualizar sozinho onde está rodando. Atualize-o por lá.';

  @override
  String serverUpdatesInstallTitle(String version) {
    return 'Atualizar o servidor para $version?';
  }

  @override
  String get serverUpdatesInstallBody =>
      'O servidor faz um backup e depois reinicia na nova versão. Os cadernos de todos param um pouco e se reconectam. Se a nova versão não iniciar, o servidor volta sozinho para esta.';

  @override
  String get serverUpdatesAutoOffTitle =>
      'Deixar de atualizar automaticamente?';

  @override
  String get serverUpdatesAutoOffBody =>
      'Você vai instalar cada atualização por aqui, inclusive as correções de segurança.';

  @override
  String get serverUpdatesAutoOff => 'Desativar';

  @override
  String get serverPage => 'Página do servidor';

  @override
  String get serverPageTip => 'Abrir a página web do servidor no navegador';

  @override
  String get serverOpenTip => 'Ver os cadernos e as configurações';

  @override
  String get serverNotebooksToJoin => 'Cadernos em que você pode entrar';

  @override
  String get serverNoNotebooks => 'Ainda nenhum.';

  @override
  String get serverRailAdmins => 'Para administradores';

  @override
  String get serverPageAccount => 'Conta';

  @override
  String get serverSearchNotebooks => 'Pesquisar cadernos';

  @override
  String get serverSearchNone => 'Nenhum caderno corresponde.';

  @override
  String get serverAddMenu => 'Adicionar';

  @override
  String get serverAdvancedLead =>
      'Configurações que a maioria dos servidores nunca muda.';

  @override
  String get serverDevicesMaxTitle => 'Dispositivos por pessoa';

  @override
  String get serverNewTeam => 'Nova equipe';

  @override
  String get serverTeamNameHint => 'Nome da equipe';

  @override
  String serverTeamMade(String name) {
    return '“$name” criada';
  }

  @override
  String get serverTeamJoinCodeHint =>
      'As pessoas usam este código para pedir para entrar';

  @override
  String get serverNewCollection => 'Nova coleção';

  @override
  String get serverCollectionNameHint => 'Nome da coleção';

  @override
  String get serverMoveTo => 'Mover para';

  @override
  String get serverNoCollection => 'Sem coleção';

  @override
  String get serverCollectionDelete => 'Apagar coleção';

  @override
  String get shareFoundBy => 'Encontrado por';

  @override
  String get shareFoundByAll => 'Todos';

  @override
  String get serverOnThisDevice => 'Neste dispositivo';

  @override
  String get serverAddToDevice => 'Adicionar a este dispositivo';

  @override
  String get serverJoinNow => 'Entrar';

  @override
  String get serverOthersMayAdd =>
      'Deixar outras pessoas adicionarem os próprios cadernos';

  @override
  String get serverOthersMayAddHint =>
      'As pessoas com quem você compartilha um caderno também podem guardar os delas aqui.';

  @override
  String serverAddedToDevice(String title) {
    return '“$title” já está neste dispositivo';
  }

  @override
  String get shareFindHeading => 'Quem pode encontrá-lo';

  @override
  String get sharePrivate => 'Privado';

  @override
  String get sharePrivateHint => 'Só quem tem um código pode entrar';

  @override
  String get shareDiscoverable => 'Visível';

  @override
  String get shareDiscoverableHint =>
      'Todos neste servidor podem vê-lo e entrar';

  @override
  String get serverSetupUpdatedTitle => 'Seu servidor está atualizado';

  @override
  String serverSetupUpdatedBody(String version) {
    return 'Agora ele roda a versão $version. Os cadernos, as pessoas e os acessos continuam como estavam.';
  }

  @override
  String get serverSetupUpdatedJoin =>
      'Para usá-lo neste dispositivo, entre com um código.';

  @override
  String nbdRemoveServerBody(String server) {
    return 'Ele fica em “$server” e nos seus outros dispositivos. Adicione-o aqui de novo em Servidores.';
  }

  @override
  String nbdRefuseUnsentServer(String server) {
    return 'Suas últimas alterações ainda não estão em “$server”, então o caderno não foi removido. Tente de novo quando estiver online.';
  }

  @override
  String get serverRoleAdmin => 'Administrador';

  @override
  String get serverRoleLead => 'Responsável';

  @override
  String get serverRoleMember => 'Membro';

  @override
  String get serverRoleOwner => 'Proprietário';

  @override
  String get serverRoleGuest => 'Compartilhado com você';

  @override
  String get serverYourDevices => 'Seus dispositivos';

  @override
  String get serverThisDevice => 'Este dispositivo';

  @override
  String serverLastSeen(String date) {
    return 'Usado pela última vez em $date';
  }

  @override
  String get serverSignOut => 'Sair';

  @override
  String get serverSignOutBody =>
      'Deixa de sincronizar com este servidor até você entrar de novo com um código. Nada é apagado no servidor.';

  @override
  String serverDevicesUsed(int used, int max) {
    return '$used de $max dispositivos em uso';
  }

  @override
  String serverDevicesEach(int count) {
    return '$count por pessoa';
  }

  @override
  String get serverDevicesMaxTip =>
      'Quantos dispositivos cada pessoa pode usar. Diminuir o número não desconecta ninguém.';

  @override
  String get serverAskedStaff => 'Pediu para entrar como funcionário';

  @override
  String get serverAskedTeam => 'Pediu para entrar numa equipe';

  @override
  String get serverStaffCode => 'Código para o pessoal';

  @override
  String get serverStaffCodeHint =>
      'Quem entra com este código espera você deixar entrar';

  @override
  String get serverStaffNoCode => 'Ainda sem código';

  @override
  String serverStaffCopyText(String address, String code) {
    return 'Entre no meu servidor do Openote como funcionário: abra o Openote, escolha Adicionar caderno, depois Entrar com um código ou link, e digite $address e $code.';
  }

  @override
  String serverMakeAdminTitle(String name) {
    return 'Tornar $name administrador?';
  }

  @override
  String get serverMakeAdminBody =>
      'Os administradores podem deixar pessoas entrar, mudar as funções delas e alterar e atualizar todo o servidor.';

  @override
  String serverUnmakeAdminTitle(String name) {
    return 'Retirar a função de administrador de $name?';
  }

  @override
  String get serverUnmakeAdminBody =>
      'Essa pessoa não vai mais poder deixar gente entrar nem alterar o servidor. Os cadernos dela continuam sendo dela.';

  @override
  String get serverChangeRole => 'Alterar';

  @override
  String get serverSuspend => 'Suspender';

  @override
  String get serverResume => 'Reativar';

  @override
  String get serverSuspended => 'Suspenso';

  @override
  String serverSuspendTitle(String name) {
    return 'Suspender $name?';
  }

  @override
  String get serverSuspendBody =>
      'A pessoa não pode entrar nem sincronizar até você reativá-la. Nada dela é apagado.';

  @override
  String get serverYouOwn => 'É seu';

  @override
  String get serverYouManage => 'Você gerencia';

  @override
  String get shareFindersCan => 'Quem o encontrar';

  @override
  String get shareOpenAll => 'Quem tiver um código, ou o encontrar, entra';

  @override
  String get shareOpenTip => 'Ligar ou desligar também muda os códigos';

  @override
  String get serverSetUpAgain => 'Configurar novamente';

  @override
  String get serverSetUpAgainTip =>
      'Instala o servidor deste app com a mesma conta da Cloudflare. Os cadernos e as pessoas ficam.';

  @override
  String get cfErrNewer =>
      'Este servidor já roda uma versão mais nova que a deste app, então nada foi alterado. Atualize o Openote e tente de novo.';

  @override
  String get serverSignInGoogle => 'Entrar com o Google';

  @override
  String get serverSignInMicrosoft => 'Entrar com a Microsoft';

  @override
  String get serverSignInTitle => 'Entrando';

  @override
  String get serverSignInBody =>
      'Conclua a entrada no navegador. Depois volte ao Openote.';

  @override
  String get serverSignInAgain => 'Abrir o navegador de novo';

  @override
  String get serverSignInOffered =>
      'Este servidor também permite entrar com uma conta.';

  @override
  String get serverErrSignInRequired =>
      'Este servidor pede que você entre primeiro com o Google ou a Microsoft.';

  @override
  String get serverSignInWrongDomain => 'Este servidor não aceita essa conta.';

  @override
  String get serverSignInNoAccount =>
      'Este servidor não conhece essa conta. Peça a um administrador que deixe você entrar.';

  @override
  String get serverSignInNotVerified =>
      'O endereço de e-mail dessa conta não foi verificado.';

  @override
  String get serverSignInTaken =>
      'Essa conta já está vinculada a outra pessoa aqui.';

  @override
  String get serverSignInCancelled => 'A entrada foi cancelada.';

  @override
  String get serverSignInExpired => 'A entrada demorou demais. Tente de novo.';

  @override
  String get serverSignInProviderError =>
      'O Google ou a Microsoft não respondeu corretamente. Tente de novo.';

  @override
  String get serverSignInButton => 'Entrar com uma conta';

  @override
  String get serverSignInButtonTip =>
      'Entrar em novos dispositivos com o Google ou a Microsoft';

  @override
  String get serverSignInSettingsTitle => 'Entrar com o Google ou a Microsoft';

  @override
  String get serverSignInSettingsBody =>
      'Num dispositivo novo, as pessoas entram com a conta em vez de digitar um código. Cada dispositivo continua com a própria chave.';

  @override
  String get serverSignInNotSetUp =>
      'Não configurado. Um administrador pode ativá-lo.';

  @override
  String get serverSignInMine => 'Sua conta';

  @override
  String serverSignInLinked(String email) {
    return 'Vinculada: $email';
  }

  @override
  String get serverSignInNotLinked =>
      'Ainda não vinculada. Vincule-a para entrar com ela em outros dispositivos.';

  @override
  String get serverSignInLink => 'Vincular minha conta';

  @override
  String get serverSignInUnlink => 'Desvincular';

  @override
  String get serverSignInTenant => 'Diretório Microsoft';

  @override
  String get serverSignInTenantHelp =>
      'O ID do diretório ou o domínio da sua organização';

  @override
  String get serverSignInClientId => 'ID de cliente';

  @override
  String get serverSignInSecret => 'Segredo do cliente';

  @override
  String get serverSignInSecretSaved => 'Salvo. Deixe vazio para mantê-lo.';

  @override
  String get serverSignInDomains => 'Domínios de e-mail autorizados';

  @override
  String get serverSignInDomainsHelp =>
      'Separe com vírgulas, por exemplo example.org. Quem tiver um deles pode entrar e recebe uma conta.';

  @override
  String get serverSignInRequire => 'Pessoas novas precisam entrar assim';

  @override
  String get serverSignInRequireHint =>
      'Só um código não deixa mais uma pessoa nova entrar.';

  @override
  String get serverSignInRedirect =>
      'Registre este endereço no Google ou na Microsoft';

  @override
  String get serverSignInSave => 'Salvar';

  @override
  String get serverSignInTurnOff => 'Desativar';

  @override
  String get serverSignInTurnOffBody =>
      'As pessoas não vão mais poder entrar em novos dispositivos com o Google ou a Microsoft. As contas já vinculadas continuam vinculadas.';

  @override
  String get serverSignInCustomOffBody =>
      'Todos continuam conectados nos dispositivos que usam agora. Em um dispositivo novo, precisam de um código de um administrador.';

  @override
  String get hintCapitalsText =>
      'O Openote põe maiúscula no início das frases.';

  @override
  String get hintTurnOff => 'Desativar';

  @override
  String get serverShareSpace => 'Espaço por pessoa';

  @override
  String get serverShareSpaceTip =>
      'Quanto espaço cada pessoa com quem você compartilha pode usar. Diminuir não apaga nada.';

  @override
  String serverSpaceEach(int gb) {
    return '$gb GB';
  }

  @override
  String get serverErrNeedsApproval =>
      'Isto aguarda a aprovação de um administrador mais antigo. O pedido já foi enviado.';

  @override
  String get serverApprovalsHeading => 'Grandes alterações em espera';

  @override
  String get serverApprovalNotebookDelete => 'Apagar um caderno';

  @override
  String get serverApprovalSpaceArchive => 'Arquivar uma equipe';

  @override
  String get serverApprovalBackupRestore => 'Restaurar um backup';

  @override
  String get serverApprovalBackupKey => 'Alterar a chave dos backups';

  @override
  String get serverApprovalServerExport =>
      'Salvar uma cópia do servidor inteiro';

  @override
  String get serverApprovalServerUpdate => 'Atualizar o servidor';

  @override
  String get serverApprovalUpdatesSettings =>
      'Alterar as atualizações automáticas';

  @override
  String get serverApprovalSigninConfig =>
      'Mudar quem pode entrar com o Google ou a Microsoft';

  @override
  String get serverApprovalSigninOff =>
      'Desativar a entrada com o Google ou a Microsoft';

  @override
  String get serverApprovalLimits => 'Diminuir um limite';

  @override
  String get serverApprovalOther => 'Uma alteração importante';

  @override
  String get serverApprovalAgreeTrust => 'Concordar e confiar';

  @override
  String serverApprovalAgreeTrustTip(String name) {
    return 'Concordar e parar de perguntar por $name a partir de agora';
  }

  @override
  String serverNewAdminUntil(String date) {
    return 'Administrador novo até $date. As alterações importantes aguardam outro administrador.';
  }

  @override
  String get serverTrust => 'Confiar';

  @override
  String get serverTrustTip => 'Deixa de perguntar por este administrador';

  @override
  String get serverActivityButton => 'Atividade';

  @override
  String get serverActivityTitle => 'Atividade';

  @override
  String serverActivityIntact(String n) {
    return 'O registro está completo. Verificado até a entrada $n.';
  }

  @override
  String get serverActivityCut =>
      'O registro está mais curto ou diferente da última vez que este dispositivo o viu. Avise os outros administradores.';

  @override
  String get serverActivityChanged =>
      'Uma entrada do registro foi alterada. Avise os outros administradores.';

  @override
  String get serverActivitySignature =>
      'O registro não está assinado com a chave deste servidor. Avise os outros administradores.';

  @override
  String get serverActivitySave => 'Salvar uma cópia do registro';

  @override
  String get serverActivitySaved => 'Salvo.';

  @override
  String get serverActivityEmpty => 'Ainda nada.';

  @override
  String get serverActivityChecking => 'Verificando o registro';

  @override
  String serverActNotebookCreate(String who, String name) {
    return '$who criou o caderno $name';
  }

  @override
  String serverActNotebookDelete(String who, String name) {
    return '$who apagou o caderno $name';
  }

  @override
  String serverActRole(String who) {
    return '$who alterou a função de alguém';
  }

  @override
  String serverActSuspend(String who) {
    return '$who suspendeu alguém';
  }

  @override
  String serverActResume(String who) {
    return '$who voltou a deixar alguém entrar';
  }

  @override
  String serverActJoin(String who) {
    return '$who deixou alguém entrar';
  }

  @override
  String serverActCode(String who) {
    return '$who criou um código';
  }

  @override
  String serverActDevice(String who) {
    return '$who desconectou um dispositivo';
  }

  @override
  String serverActUpdate(String who) {
    return '$who atualizou o servidor';
  }

  @override
  String serverActBackup(String who) {
    return '$who fez um backup do servidor';
  }

  @override
  String serverActRestore(String who) {
    return '$who restaurou um backup';
  }

  @override
  String serverActBackupKey(String who) {
    return '$who alterou a chave dos backups';
  }

  @override
  String serverActExport(String who) {
    return '$who salvou uma cópia do servidor inteiro';
  }

  @override
  String serverActSignin(String who) {
    return '$who alterou a entrada com o Google ou a Microsoft';
  }

  @override
  String serverActRequest(String who, String what) {
    return '$who pediu: $what';
  }

  @override
  String serverActAgreed(String who) {
    return '$who concordou com um pedido';
  }

  @override
  String serverActDeclined(String who) {
    return '$who recusou um pedido';
  }

  @override
  String serverActTrust(String who) {
    return '$who confiou num administrador';
  }

  @override
  String serverActSettings(String who) {
    return '$who alterou uma configuração';
  }

  @override
  String serverActSignedOutAll(String who) {
    return '$who desconectou todos';
  }

  @override
  String serverActOther(String who) {
    return '$who alterou algo neste servidor';
  }

  @override
  String get serverActServer => 'O servidor';

  @override
  String cfErrTaken(String name) {
    return 'Esta conta já tem algo chamado “$name” que não é um servidor Openote. O Openote não vai alterá-lo. Escolha outro nome.';
  }

  @override
  String get cfErrNameBad =>
      'Use só letras, números e hifens. Não pode começar nem terminar com hífen.';

  @override
  String cfAddressIs(String address) {
    return 'O endereço será $address';
  }

  @override
  String get cfDifferentToken => 'Usar outro token';

  @override
  String get serverMoveChoose => 'Escolha em qual servidor colocá-lo.';

  @override
  String get cfSignIn => 'Entrar com a Cloudflare';

  @override
  String get cfSignInBody =>
      'Entre no Cloudflare pelo navegador. O Openote configura o servidor. Ele continua conectado neste dispositivo para atualizar o servidor depois. Você pode sair quando quiser.';

  @override
  String cfSignInSaid(String said) {
    return 'A Cloudflare respondeu: $said';
  }

  @override
  String get signInPageOpen => 'Abrir o Openote';

  @override
  String addrNameTakenTry(String name, String suggestion) {
    return '“$name” já é usado nesta conta. Nada foi alterado. Tente $suggestion.';
  }

  @override
  String get addrTakenNoneFree =>
      'Todos os endereços parecidos já são usados nesta conta. Tente outro nome.';

  @override
  String get cfErrNotFoundHere =>
      'Esse servidor não está nesta conta da Cloudflare. Entre na conta em que ele foi configurado.';

  @override
  String get cfErrNoRightsSignIn =>
      'O seu login na Cloudflare não inclui uma permissão de que o Openote precisa. Saia e entre de novo. Nada foi alterado.';

  @override
  String get cfErrSignInEnded =>
      'Sua entrada na Cloudflare expirou. Entre de novo.';

  @override
  String get cfStepCheckSignIn => 'Entrada e conta verificadas';

  @override
  String get serverUpdatesSignIn =>
      'Para atualizar este servidor, entre na Cloudflare. Nada fica guardado no servidor nem neste dispositivo.';

  @override
  String get serverUpdateSignInButton => 'Atualizar com a Cloudflare';

  @override
  String get cfTokenForgotten =>
      'O Openote não guarda mais um token da Cloudflare. O que estava guardado neste dispositivo foi removido. Você também pode apagá-lo na Cloudflare, em Meu perfil e Tokens de API.';

  @override
  String get navIconAndColour => 'Ícone e cor';

  @override
  String get navAddDivider => 'Adicionar divisor';

  @override
  String get navDivider => 'Divisor';

  @override
  String get navAddLabel => 'Adicionar rótulo';

  @override
  String get settingsSidebarIcons => 'Ícones da barra lateral';

  @override
  String get iconOwn => 'Ícone habitual';

  @override
  String get iconEmoji => 'Emoji';

  @override
  String get iconNoColour => 'Sem cor';

  @override
  String get iconBook => 'Livro';

  @override
  String get iconSchool => 'Escola';

  @override
  String get iconScience => 'Ciência';

  @override
  String get iconBiology => 'Biologia';

  @override
  String get iconMaths => 'Matemática';

  @override
  String get iconFunction => 'Soma';

  @override
  String get iconCode => 'Código';

  @override
  String get iconGlobe => 'Globo';

  @override
  String get iconLaw => 'Direito';

  @override
  String get iconArt => 'Arte';

  @override
  String get iconMusic => 'Música';

  @override
  String get iconFilm => 'Filme';

  @override
  String get iconSport => 'Esporte';

  @override
  String get iconFood => 'Comida';

  @override
  String get iconTravel => 'Viagem';

  @override
  String get iconWork => 'Trabalho';

  @override
  String get iconHome => 'Casa';

  @override
  String get iconMoney => 'Dinheiro';

  @override
  String get iconHeart => 'Coração';

  @override
  String get iconNature => 'Natureza';

  @override
  String get iconIdea => 'Ideia';

  @override
  String get iconStar => 'Estrela';

  @override
  String get serverWhereDockerHint => 'Em um dispositivo seu';

  @override
  String get dkTitle => 'Docker';

  @override
  String get dkMissing =>
      'O Docker roda o servidor. Instale-o e abra-o. Esta tela continua sozinha.';

  @override
  String get dkLooking => 'Procurando o Docker.';

  @override
  String get dkStarting =>
      'O Openote está abrindo o Docker. A primeira vez pode levar um minuto.';

  @override
  String get dkLookingLine => 'Procurando o Docker';

  @override
  String get dkFoundLine => 'Docker encontrado';

  @override
  String get dkRunningLine => 'Docker em execução';

  @override
  String get dkGet => 'Obter o Docker';

  @override
  String get dkPickAddress => 'Escolha um endereço';

  @override
  String get dkAddressName => 'Nome';

  @override
  String get dkAddressZone => 'Endereço web';

  @override
  String get dkNoZones =>
      'Esta conta ainda não tem um endereço web. Adicione um na Cloudflare e cole o token de novo.';

  @override
  String get dkStepDocker => 'Docker em execução';

  @override
  String get dkStepDownload => 'Servidor baixado';

  @override
  String get dkStepServer => 'Servidor iniciado';

  @override
  String get dkStepTunnel => 'Endereço criado';

  @override
  String get dkStepReady => 'Testado de fora';

  @override
  String get dkErrPull =>
      'O Docker não conseguiu baixar o servidor. Verifique se este dispositivo está online.';

  @override
  String dkErrTaken(String name) {
    return '$name já é usado por outra coisa. Nada foi alterado.';
  }

  @override
  String get dkErrNotReady =>
      'O servidor não respondeu de fora. Tente de novo em um minuto.';

  @override
  String get dkErrFiles =>
      'O Openote não conseguiu salvar o servidor neste dispositivo.';

  @override
  String get dkErrOff => 'O Docker parou. Abra-o e tente de novo.';

  @override
  String get dkErrRun => 'O Docker não conseguiu iniciar o servidor.';

  @override
  String get dkChangeAddress => 'Alterar endereço';

  @override
  String get dkDeviceOn =>
      'Os outros só conseguem acessá-lo enquanto este dispositivo estiver ligado.';

  @override
  String get dkErrNoRights =>
      'O seu login na Cloudflare não pode criar o endereço. Saia e entre de novo.';

  @override
  String get insertFlowchart => 'Fluxograma';

  @override
  String get flowShape => 'Forma';

  @override
  String get flowStart => 'Início ou fim';

  @override
  String get flowStep => 'Passo';

  @override
  String get flowDecision => 'Decisão';

  @override
  String get flowInput => 'Entrada ou saída';

  @override
  String get flowDocument => 'Documento';

  @override
  String get flowData => 'Dados guardados';

  @override
  String get flowSub => 'Outro fluxograma';

  @override
  String get flowJump => 'Salto';

  @override
  String get flowRoute => 'Percurso';

  @override
  String get flowRouteElbow => 'Com cantos';

  @override
  String get flowRouteStraight => 'Reta';

  @override
  String get flowRouteCurve => 'Curva';

  @override
  String get flowHeads => 'Pontas de seta';

  @override
  String get flowHeadsEnd => 'No fim';

  @override
  String get flowHeadsBoth => 'Nas duas pontas';

  @override
  String get flowHeadsNone => 'Sem pontas';

  @override
  String get flowLine => 'Linha';

  @override
  String get flowLineSolid => 'Contínua';

  @override
  String get flowLineDashed => 'Tracejada';

  @override
  String get flowColourNone => 'Sem cor';

  @override
  String flowAdd(String keys) {
    return 'Próxima forma ($keys)';
  }

  @override
  String a11yFlowShape(String shape, String text) {
    return '$shape: $text';
  }

  @override
  String a11yFlowArrow(String from, String to) {
    return 'Seta de $from para $to';
  }

  @override
  String get a11yFlowNothing => 'nada';

  @override
  String get kmFlowNext => 'Adicionar a próxima forma nessa direção';

  @override
  String get flowYes => 'Sim';

  @override
  String get flowNo => 'Não';

  @override
  String get serverUnblockJoin => 'Desbloquear entrada';

  @override
  String get serverUnblockJoinTip =>
      'Permite que quem digitou códigos errados demais tente de novo';

  @override
  String get serverUnblockedJoin => 'Entrada desbloqueada';

  @override
  String get serverFinishTitle => 'Concluir um servidor';

  @override
  String get serverRecoveryFile => 'Código de recuperação do Openote';

  @override
  String get serverCodeMistyped =>
      'Há um erro de digitação neste código. Verifique cada dígito.';

  @override
  String serverErrGuesses(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '1 minuto',
    );
    return 'Foram digitados códigos errados demais. Você poderá usar um código em $_temp0.';
  }

  @override
  String serverBlockTitle(String server) {
    return 'A entrada em $server foi bloqueada';
  }

  @override
  String serverBlockRecoveryTitle(String server) {
    return 'Alguém tentou assumir o controle de $server';
  }

  @override
  String serverBlockNetwork(int tries, String network) {
    return 'Vieram $tries códigos errados de $network.';
  }

  @override
  String serverBlockHere(int tries, String network) {
    return 'Vieram $tries códigos errados da sua própria rede, $network.';
  }

  @override
  String serverBlockAll(int tries) {
    return 'Vieram $tries códigos errados de várias redes.';
  }

  @override
  String serverBlockRecovery(int tries, String network) {
    return 'Vieram $tries códigos de recuperação errados de $network.';
  }

  @override
  String serverBlockUntil(String when, String time) {
    return 'Bloqueado: $when. Termina: $time';
  }

  @override
  String serverBlockOver(String when) {
    return 'Bloqueado: $when. Já terminou.';
  }

  @override
  String serverBlockOpen(String names) {
    return 'Aqui as pessoas entram sem pedir. Verifique quem entrou: $names';
  }

  @override
  String get serverBlockSafe => 'Ninguém pode entrar sem ser aceito.';

  @override
  String get serverActBlocked =>
      'A entrada com códigos foi bloqueada depois de códigos errados demais';

  @override
  String get serverActBlockedRecovery =>
      'A recuperação foi bloqueada depois de códigos errados demais';

  @override
  String serverActUnblocked(String who) {
    return '$who desbloqueou a entrada';
  }

  @override
  String serverErrGuessesDevice(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours horas',
      one: '1 hora',
    );
    return 'Foram digitados códigos errados demais neste dispositivo. Você poderá usar um código em $_temp0.';
  }

  @override
  String serverBlockDeviceTitle(String server) {
    return 'Um dispositivo foi bloqueado em $server';
  }

  @override
  String serverBlockDevice(
      int tries, String device, String network, String person) {
    return '$tries códigos errados vieram de $device ($network), conectado como $person.';
  }

  @override
  String serverBlockDeviceUnknown(int tries, String network) {
    return '$tries códigos errados vieram de um dispositivo em $network. Ele não está conectado aqui.';
  }

  @override
  String get serverUnblockDevice => 'Desbloquear dispositivo';

  @override
  String get serverUnblockDeviceTip =>
      'Permite que este dispositivo volte a usar um código';

  @override
  String get serverUnblockedDevice => 'Dispositivo desbloqueado';

  @override
  String get serverActBlockedDevice =>
      'Um dispositivo foi bloqueado depois de códigos errados demais';

  @override
  String serverActUnblockedDevice(String who) {
    return '$who desbloqueou um dispositivo';
  }

  @override
  String serverActMail(String who) {
    return '$who alterou os alertas por e-mail';
  }

  @override
  String get serverApprovalMailConfig => 'Alterar os alertas por e-mail';

  @override
  String get serverApprovalMailOff => 'Desativar os alertas por e-mail';

  @override
  String get serverMailButton => 'Alertas por e-mail';

  @override
  String get serverMailTip =>
      'Receber um e-mail quando alguém atacar este servidor';

  @override
  String get serverMailBody =>
      'O servidor escreve para você da sua própria caixa de e-mail quando bloqueia códigos errados, quando o código de recuperação é usado e quando alguém vira administrador.';

  @override
  String get serverMailAddress => 'Enviar de';

  @override
  String get serverMailServer => 'Servidor de e-mail';

  @override
  String get serverMailUser => 'Nome de usuário';

  @override
  String get serverMailPassword => 'Senha';

  @override
  String get serverMailPasswordHint =>
      'Use uma senha de app da sua conta de e-mail';

  @override
  String get serverMailPasswordKept => 'Deixe vazio para mantê-la';

  @override
  String get serverMailTo => 'Enviar para';

  @override
  String serverMailSent(String to) {
    return 'E-mail de teste enviado para $to';
  }

  @override
  String serverMailLast(String when) {
    return 'Último e-mail: $when';
  }

  @override
  String serverMailFailed(String when) {
    return 'O e-mail de $when não pôde ser enviado. O servidor tenta de novo.';
  }

  @override
  String get serverMailOff => 'Desativar';

  @override
  String get serverMailErrRefused => 'O servidor de e-mail recusou essa senha.';

  @override
  String get serverMailErrReach =>
      'Não foi possível acessar o servidor de e-mail.';

  @override
  String get serverMailErrInsecure =>
      'Esse servidor de e-mail não tem conexão segura, então a senha não foi enviada.';

  @override
  String get serverMailErrTo =>
      'O servidor de e-mail recusou um endereço em “Enviar para”.';

  @override
  String get serverMailErrPort =>
      'Use a porta 465, 587 ou 2525 para o servidor de e-mail.';

  @override
  String get serverMailErrOld =>
      'Atualize primeiro o servidor. Esta versão não consegue enviar e-mails.';

  @override
  String get insertDiagram => 'Diagrama';

  @override
  String get diagramSearch => 'Pesquisar diagramas';

  @override
  String get diagramNoMatch => 'Nenhum diagrama correspondente.';

  @override
  String get diagramGroupShapes => 'Formas e setas';

  @override
  String get diagramGroupComputing => 'Informática';

  @override
  String get diagramGroupScience => 'Ciências e matemática';

  @override
  String get diagramMindMap => 'Mapa mental';

  @override
  String get diagramMindMapWords => 'brainstorming, ideias, aranha, tema';

  @override
  String get diagramOrgChart => 'Organograma';

  @override
  String get diagramOrgChartWords => 'organização, hierarquia, equipe, árvore';

  @override
  String get diagramDecisionTree => 'Árvore de decisão';

  @override
  String get diagramDecisionTreeWords =>
      'escolhas, opções, probabilidade, ramos';

  @override
  String get diagramConceptMap => 'Mapa conceitual';

  @override
  String get diagramConceptMapWords => 'ideias, relações, conexões';

  @override
  String get diagramFamilyTree => 'Árvore genealógica';

  @override
  String get diagramFamilyTreeWords =>
      'genealogia, antepassados, família, pais';

  @override
  String get diagramCycle => 'Ciclo';

  @override
  String get diagramCycleWords => 'círculo, laço, anel, ciclo da água';

  @override
  String get diagramDatabase => 'Banco de dados';

  @override
  String get diagramDatabaseWords =>
      'ER, ERD, entidade relacionamento, SQL, tabelas, esquema';

  @override
  String get diagramClasses => 'Classes';

  @override
  String get diagramClassesWords => 'UML, diagrama de classes, objeto, herança';

  @override
  String get diagramState => 'Estados';

  @override
  String get diagramStateWords =>
      'máquina de estados, autômato, UML, transição';

  @override
  String get diagramNetwork => 'Rede';

  @override
  String get diagramNetworkWords => 'servidor, roteador, internet, topologia';

  @override
  String get diagramFoodWeb => 'Teia alimentar';

  @override
  String get diagramFoodWebWords =>
      'cadeia alimentar, ecossistema, biologia, animais';

  @override
  String get diagramFlowchartWords =>
      'passos, algoritmo, processo, fluxo, programa';

  @override
  String get flowEllipse => 'Oval';

  @override
  String get flowEntity => 'Lista com título';

  @override
  String get flowHeadsMany => 'Um para muitos';

  @override
  String get flowTidy => 'Organizar';

  @override
  String get flowStepThrough => 'Passo a passo';

  @override
  String get flowWalkAgain => 'Recomeçar';

  @override
  String get diagramGroupCharts => 'Gráficos';

  @override
  String get chartBar => 'Barras';

  @override
  String get chartBarWords => 'gráfico de barras, colunas, comparar';

  @override
  String get chartLine => 'Linhas';

  @override
  String get chartLineWords => 'gráfico de linhas, tendência, tempo';

  @override
  String get chartPie => 'Pizza';

  @override
  String get chartPieWords => 'gráfico de pizza, setores, porcentagem, partes';

  @override
  String get chartScatter => 'Dispersão';

  @override
  String get chartScatterWords => 'pontos, correlação, ajuste, xy';

  @override
  String get chartStacked => 'Empilhado';

  @override
  String get chartStackedWords => 'barras empilhadas, partes, total';

  @override
  String get chartArea => 'Área';

  @override
  String get chartAreaWords => 'gráfico de área, tempo';

  @override
  String get chartHistogram => 'Histograma';

  @override
  String get chartHistogramWords => 'frequência, distribuição, estatística';

  @override
  String get chartBox => 'Diagrama de caixa';

  @override
  String get chartBoxWords => 'mediana, quartis, valores atípicos, estatística';

  @override
  String get chartRadar => 'Radar';

  @override
  String get chartRadarWords => 'aranha, habilidades, comparar';

  @override
  String get chartHeatmap => 'Mapa de calor';

  @override
  String get chartHeatmapWords => 'grade, matriz, intensidade';

  @override
  String get chartTreemap => 'Mapa de árvore';

  @override
  String get chartTreemapWords => 'treemap, blocos, partes, orçamento';

  @override
  String get chartSankey => 'Fluxos';

  @override
  String get chartSankeyWords => 'sankey, energia, dinheiro, origem e destino';

  @override
  String get chartPyramid => 'Pirâmide';

  @override
  String get chartPyramidWords => 'triângulo, níveis, camadas, ecologia';

  @override
  String get chartFunnel => 'Funil';

  @override
  String get chartFunnelWords => 'etapas, conversão, vendas';

  @override
  String chartSeries(String n) {
    return 'Série $n';
  }

  @override
  String get chartKind => 'Tipo de gráfico';

  @override
  String get chartNumbers => 'Números';

  @override
  String get chartTitle => 'Título';

  @override
  String get chartGoToTable => 'Ir para a tabela';

  @override
  String get chartUnlink => 'Separar da tabela';

  @override
  String get chartNothing => 'Ainda sem números';

  @override
  String a11yChart(String kind, String data) {
    return 'Gráfico, $kind: $data';
  }

  @override
  String get flowWords => 'Texto';

  @override
  String get flowFrame => 'Moldura';

  @override
  String get diagramNotRead => 'Algo neste texto Mermaid não pode ser lido.';

  @override
  String get serverOffsiteKindGoogle => 'Google Drive';

  @override
  String get serverOffsiteKindOneDrive => 'OneDrive';

  @override
  String get serverOffsiteDriveHint =>
      'O servidor só acessa as cópias que ele coloca lá';

  @override
  String get serverOffsiteSignIn => 'Entrar';

  @override
  String get serverOffsiteSignInAgain => 'Entrar de novo';

  @override
  String serverOffsiteCodeHow(String site) {
    return 'Digite este código em $site, em qualquer dispositivo.';
  }

  @override
  String get serverOffsiteOpenPage => 'Abrir página';

  @override
  String get serverOffsiteWaiting => 'Aguardando você entrar…';

  @override
  String get serverOffsiteErrDeclined =>
      'A entrada não foi concluída. Tente de novo.';

  @override
  String get serverOffsiteErrFull =>
      'Não há mais espaço lá para uma cópia. Libere espaço e copie de novo.';

  @override
  String get serverOffsiteErrSignIn =>
      'O servidor não está mais conectado lá. Nada está sendo copiado.';

  @override
  String get serverOffsiteTrying =>
      'A cópia foi interrompida. Continua sozinha.';

  @override
  String get serverRollbackRunning =>
      'Voltando agora. Isso pode levar alguns minutos.';

  @override
  String get serverRollbackBack =>
      'As pessoas e os dispositivos removidos desde então voltam a ter acesso. Verifique-os depois.';

  @override
  String serverActRollback(String who) {
    return '$who voltou o servidor para um momento anterior';
  }

  @override
  String get serverActRollbackFailed =>
      'Não foi possível voltar a um momento anterior';

  @override
  String get serverActRollbackKept =>
      'O acesso encerrado desde então continua encerrado';

  @override
  String get serverErrNoAdminThen =>
      'Nenhum admin daquela época pode entrar agora. Use o código de recuperação.';

  @override
  String get serverErrPutAside =>
      'Esse momento é anterior à última restauração e não pode ser usado agora. Desfaça primeiro o último retorno no tempo ou use o comando de restauração no servidor.';

  @override
  String serverActOffsite(String who) {
    return '$who alterou para onde o servidor é copiado';
  }

  @override
  String get serverActOffsiteFailed =>
      'Uma cópia para outro local não funcionou';

  @override
  String get serverApprovalOffsiteOff => 'Parar de copiar para outro local';

  @override
  String get flowLineThick => 'Grossa';

  @override
  String get flowLineDotted => 'Pontilhada';

  @override
  String get flowHeadsOne => 'Um para um';

  @override
  String get kmFlowLook => 'Mudar a forma, a linha ou a cor';

  @override
  String get kmFlowGo => 'Ir para a próxima forma ou seta';

  @override
  String get kmFlowWords => 'Entrar no texto';

  @override
  String get kmFlowBack => 'Retirar uma forma nova vazia';

  @override
  String get kmFlowJoin => 'Conectar a uma forma existente';

  @override
  String get flowMakeCards => 'Criar cartões';

  @override
  String get flowNoCards => 'Remover cartões';

  @override
  String get diagramGroupPlans => 'Planos';

  @override
  String get diagramGroupComparing => 'Comparar';

  @override
  String get diagramProcess => 'Processo';

  @override
  String get diagramProcessWords => 'raias, quem faz o quê, negócio, BPMN';

  @override
  String get diagramTimeline => 'Linha do tempo';

  @override
  String get diagramTimelineWords =>
      'história, eventos, datas, cronologia, anos';

  @override
  String get chartGantt => 'Gantt';

  @override
  String get chartGanttWords => 'plano de projeto, cronograma, tarefas, prazos';

  @override
  String get diagramCriticalPath => 'Caminho crítico';

  @override
  String get diagramCriticalPathWords =>
      'CPM, PERT, rede do projeto, dependências, caminho mais longo';

  @override
  String get diagramJourney => 'Jornada';

  @override
  String get diagramJourneyWords =>
      'jornada do cliente, experiência, humor, emoções';

  @override
  String get diagramVenn => 'Venn';

  @override
  String get diagramVennWords =>
      'conjuntos, sobreposição, círculos, em comum, união, interseção';

  @override
  String get diagramQuadrant => 'Quadrantes';

  @override
  String get diagramQuadrantWords =>
      'matriz, urgente importante, prioridades, esforço impacto';

  @override
  String get diagramSwot => 'SWOT';

  @override
  String get diagramSwotWords =>
      'FOFA, forças, fraquezas, oportunidades, ameaças, análise';

  @override
  String get swotStrengths => 'Forças';

  @override
  String get swotWeaknesses => 'Fraquezas';

  @override
  String get swotOpportunities => 'Oportunidades';

  @override
  String get swotThreats => 'Ameaças';

  @override
  String get diagramFishbone => 'Espinha de peixe';

  @override
  String get diagramFishboneWords =>
      'Ishikawa, causa e efeito, causa raiz, problema';

  @override
  String get diagramSequence => 'Sequência';

  @override
  String get diagramSequenceWords =>
      'UML, mensagens, linha de vida, protocolo, chamadas';

  @override
  String get diagramSystem => 'Sistema';

  @override
  String get diagramSystemWords =>
      'arquitetura, C4, componentes, serviços, nuvem';

  @override
  String get diagramLogicGates => 'Portas lógicas';

  @override
  String get diagramLogicGatesWords =>
      'AND, OR, NOT, digital, booleano, eletrônica';

  @override
  String get diagramGit => 'Git';

  @override
  String get diagramGitWords => 'ramos, commits, merge, controle de versão';

  @override
  String get diagramCircuit => 'Circuito';

  @override
  String get diagramCircuitWords =>
      'eletricidade, resistor, pilha, lâmpada, interruptor, física';

  @override
  String get diagramForces => 'Forças';

  @override
  String get diagramForcesWords =>
      'corpo livre, física, gravidade, atrito, vetores';

  @override
  String get diagramRays => 'Raios';

  @override
  String get diagramRaysWords => 'luz, lente, óptica, foco, imagem, física';

  @override
  String get diagramEnergyLevels => 'Níveis de energia';

  @override
  String get diagramEnergyLevelsWords =>
      'elétrons, átomo, fóton, emissão, espectro, química';

  @override
  String get diagramPedigree => 'Heredograma';

  @override
  String get diagramPedigreeWords =>
      'genética, herança, característica, biologia, gerações';

  @override
  String get diagramPunnett => 'Punnett';

  @override
  String get diagramPunnettWords =>
      'quadro, genética, alelos, cruzamento, dominante, recessivo, biologia';

  @override
  String get diagramNumberLine => 'Reta numérica';

  @override
  String get diagramNumberLineWords =>
      'matemática, desigualdade, intervalo, inteiros';

  @override
  String get flowRun => 'Executar';

  @override
  String get flowRunOn => 'Executar até o fim';

  @override
  String get flowCodeToPage => 'Adicionar à página';

  @override
  String flowNoValue(String name) {
    return '$name ainda não tem valor';
  }

  @override
  String get flowCantWork => 'Não é possível calcular';

  @override
  String flowStillGoing(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Ainda em andamento após $countString etapas';
  }

  @override
  String get serverCodeOpenFile => 'Abrir um arquivo salvo';

  @override
  String get serverCodeFileNone => 'Não há nenhum código nesse arquivo.';

  @override
  String get serverBackupKeyFile => 'Chave dos backups do Openote';

  @override
  String get deviceBrowser => 'Um navegador';

  @override
  String get barPenThinner => 'Mais fino';

  @override
  String get barPenThicker => 'Mais grosso';

  @override
  String addDeviceAccount(String signIn) {
    return 'Ou, depois de vincular sua conta, escolha $signIn lá em vez de digitar o código.';
  }

  @override
  String get deviceMineOther => 'Seu outro dispositivo';

  @override
  String viewerAskTitle(String what) {
    return 'Pedir para ver “$what”';
  }

  @override
  String get viewerYourName => 'Seu nome';

  @override
  String viewerAsk(String owner) {
    return 'Perguntar a $owner';
  }

  @override
  String get viewerAskOwner => 'o proprietário';

  @override
  String viewerWaitingTitle(String owner) {
    return 'Aguardando $owner';
  }

  @override
  String get viewerWaitingBody =>
      'O proprietário foi avisado. Esta página abre o caderno sozinha assim que você for aceito.';

  @override
  String get viewerDeclined => 'Você não foi aceito.';

  @override
  String get viewerClosed =>
      'Este link não abre na web. Pergunte ao proprietário ou abra-o no Openote.';

  @override
  String get viewerOffline =>
      'Não foi possível acessar o servidor. Verifique sua conexão e tente de novo.';

  @override
  String get viewerTryAgain => 'Tentar novamente';

  @override
  String get shareWebTitle => 'Abrir também no navegador';

  @override
  String get shareWebOn =>
      'Quem entrar pode lê-lo no navegador, mas não alterá-lo.';

  @override
  String get shareWebOff => 'Desativado. Só o app do Openote abre.';

  @override
  String get viewerRemember => 'Lembrar este navegador';

  @override
  String get viewerRememberHint =>
      'Deixe desativado em um computador compartilhado.';

  @override
  String get viewerNothing =>
      'Ainda não foi aberto nada na web para você. Pergunte ao proprietário.';

  @override
  String get viewerSignInTitle => 'Entre para ler seus cadernos';

  @override
  String get serverDevicesSelfAdd =>
      'Permitir que adicionem os próprios dispositivos';

  @override
  String get serverDevicesSelfAddHint =>
      'Se desativado, só um administrador pode conectar uma pessoa em um novo dispositivo.';

  @override
  String get serverTogetherTitle => 'Como os membros trabalham juntos?';

  @override
  String get serverApart => 'Separadamente';

  @override
  String get serverApartHint =>
      'Cada membro vê o próprio trabalho. Os responsáveis veem o de todos';

  @override
  String get serverTogether => 'Juntos';

  @override
  String get serverTogetherHint =>
      'Os membros veem o trabalho uns dos outros e podem compartilhar links';

  @override
  String get addrErrBad =>
      'Use letras, números e hifens, com um ponto entre as partes. No máximo quatro partes.';

  @override
  String get addrDeepTunnel =>
      'O certificado gratuito da Cloudflare cobre uma parte antes do domínio, como notes.example.com. Mais partes precisam de um certificado pago da Cloudflare. Use uma parte ou configure primeiro esse certificado.';

  @override
  String get addrNoDomains =>
      'Para usar seu próprio domínio, crie o token de novo com Abrir a Cloudflare, para que ele veja seus domínios.';

  @override
  String addrTakenTry(String address) {
    return 'Esse endereço já é usado por algo nesta conta. Nada foi alterado. Experimente $address.';
  }

  @override
  String get addDeviceHow =>
      'No novo dispositivo, escolha Adicionar caderno, depois Entrar com um código ou link, e digite isto.';

  @override
  String get addDeviceOnlyYours =>
      'Só para um dispositivo seu. Nunca leia em voz alta nem envie para ninguém.';

  @override
  String get addDeviceWaiting => 'Aguardando o dispositivo';

  @override
  String get addDeviceGone =>
      'Esse código não funciona mais. Ele expirou ou foi digitado errado três vezes.';

  @override
  String get addDeviceIsYours => 'Este dispositivo é seu?';

  @override
  String addDeviceActs(String server) {
    return 'Ele vai agir como você em “$server”.';
  }

  @override
  String addDeviceActsAdmin(String server) {
    return 'Ele vai agir como você em “$server”, inclusive como administrador.';
  }

  @override
  String get addDeviceAsked =>
      'Alguém pediu o código a você? Escolha Não é meu.';

  @override
  String get addDeviceMine => 'É meu';

  @override
  String get addDeviceNotMine => 'Não é meu';

  @override
  String addDeviceDone(String device) {
    return '“$device” é seu';
  }

  @override
  String addDeviceDoneBody(String server) {
    return 'Seus cadernos em “$server” estão a caminho dele.';
  }

  @override
  String get addDeviceOthers => 'Adicione-o aos seus outros servidores';

  @override
  String get addDeviceOffered => 'Entra quando o Openote estiver aberto lá';

  @override
  String joinAreYou(String name) {
    return 'Você é $name?';
  }

  @override
  String joinPersonsDevice(String name) {
    return 'Dispositivo de $name';
  }

  @override
  String joinActsAs(String name, String server) {
    return 'Este dispositivo vai agir como $name em “$server”, com todos os cadernos de $name que estão lá.';
  }

  @override
  String get joinSomeoneElses =>
      'Quer o caderno de outra pessoa? Peça que ela o compartilhe.';

  @override
  String joinIAm(String name) {
    return 'Sou $name';
  }

  @override
  String joinWaitTitle(String device) {
    return 'Aguardando “$device”';
  }

  @override
  String joinWaitBody(String device) {
    return 'Escolha É meu em “$device”.';
  }

  @override
  String joinNotYours(String device) {
    return '“$device” não aceitou. Obtenha lá um novo código e tente de novo.';
  }

  @override
  String get serverErrWrongCode =>
      'Esse código não funcionou. Verifique-o no seu outro dispositivo e tente de novo.';

  @override
  String get serverErrSignedIn =>
      'Este dispositivo já está nesse servidor como outra pessoa.';

  @override
  String get serverErrDevicesOff =>
      'Adicionar dispositivos está desativado neste servidor. Peça a um administrador.';

  @override
  String get serverCodeShort =>
      'Falta um. Se o seu código for como ABCD-EFGH, digite o hífen também.';

  @override
  String get yourDevicesHint =>
      'Adicione um ou remova um que você não usa mais';

  @override
  String yourDevicesAddedBy(String device) {
    return 'adicionado por $device';
  }

  @override
  String get yourDevicesEmpty =>
      'Seus dispositivos compartilham cadernos por um servidor. Configure um ou entre em um, e depois adicione seus outros dispositivos aqui.';

  @override
  String get yourDevicesAlso => 'Também nos seus outros dispositivos';

  @override
  String yourDevicesOn(String devices) {
    return 'Em $devices';
  }

  @override
  String yourDevicesAllow(String devices) {
    return 'Abra o Openote em $devices e escolha Permitir';
  }

  @override
  String get yourDevicesJoining => 'Entrando';

  @override
  String get yourDevicesRefused => 'Seu outro dispositivo escolheu Agora não';

  @override
  String get yourDevicesNotThere => 'Seu outro dispositivo não está mais nele';

  @override
  String get yourDevicesOff =>
      'Adicionar dispositivos está desativado lá. Peça a um administrador';

  @override
  String get yourDevicesSignedOut =>
      'Este dispositivo saiu. Adicione-o de novo com um código primeiro';

  @override
  String get yourDevicesFailed => 'Não foi possível entrar';

  @override
  String yourDevicesElse(String name) {
    return 'Este dispositivo está nele como $name, não como você no seu outro dispositivo';
  }

  @override
  String get yourDevicesRemove => 'Remover dispositivo';

  @override
  String yourDevicesAddTo(String server) {
    return 'Adicionar a “$server”';
  }

  @override
  String yourDevicesSignOut(String server) {
    return 'Sair de “$server”';
  }

  @override
  String yourDevicesSignOutTitle(String device, String server) {
    return 'Sair de “$server” em “$device”?';
  }

  @override
  String yourDevicesMenu(String device) {
    return 'Mais para “$device”';
  }

  @override
  String yourDevicesRemoveTitle(String device) {
    return 'Remover “$device”?';
  }

  @override
  String yourDevicesRemoveBody(String servers) {
    return 'Ele sai de $servers e não pode entrar em mais nada como você.';
  }

  @override
  String get yourDevicesRemoveNotes =>
      'As notas que já estão nele continuam nele. Se ele foi roubado, mude as senhas que você usou nele.';

  @override
  String yourDevicesRemoveAlso(String device) {
    return 'Remover também “$device”, adicionado por ele';
  }

  @override
  String yourDevicesRemoved(String device) {
    return '“$device” foi removido';
  }

  @override
  String get yourDevicesOut => 'Desconectado';

  @override
  String get yourDevicesAway =>
      'Não foi possível acessar. O Openote continua tentando';

  @override
  String get yourDevicesNotHere =>
      'Este dispositivo não está nele. Peça ao administrador que desconecte o outro';

  @override
  String get yourDevicesHide => 'Ocultar dos meus outros dispositivos';

  @override
  String get yourDevicesHideHint =>
      'Se ativado, eles não ficam sabendo que você está neste servidor.';

  @override
  String ownAskTitle(String device, String server) {
    return 'Deixar “$device” entrar em “$server”?';
  }

  @override
  String ownAskBody(String name) {
    return 'Seu dispositivo. Ele entra como você, $name.';
  }

  @override
  String ownAskReplaces(String device) {
    return 'Você está no limite de dispositivos lá, então “$device” vai sair. Escolha Permitir de novo se estiver tudo bem.';
  }

  @override
  String ownAskAway(String servers) {
    return 'O Openote precisa verificar com $servers primeiro e não consegue acessar. Tente de novo mais tarde.';
  }

  @override
  String get ownAllow => 'Permitir';

  @override
  String ownOfferTitle(String devices, String server) {
    return '$devices também está em “$server”';
  }

  @override
  String get ownOfferBody => 'Entrar também neste dispositivo?';

  @override
  String ownAddedTitle(String device) {
    return '“$device” foi adicionado aos seus dispositivos';
  }

  @override
  String get ownAddedBody => 'Se não foi você, escolha Não é meu.';

  @override
  String ownJoinedTitle(String server) {
    return 'Este dispositivo entrou em “$server”';
  }

  @override
  String deviceLineYours(String a, String b) {
    return '“$a” e “$b” são seus';
  }

  @override
  String deviceLineAsking(String a, String b) {
    return '“$a” e “$b”, ainda não são os dois seus';
  }

  @override
  String get yourDevice => 'Seu dispositivo';

  @override
  String get handoutSectionName => 'Material recebido';

  @override
  String get navMenuHandOut => 'Distribuir';

  @override
  String get handoutTitle => 'Distribuir esta página';

  @override
  String get handoutWho => 'Quem recebe uma cópia';

  @override
  String get handoutEveryone => 'Toda a equipe';

  @override
  String get handoutChosen => 'Membros escolhidos';

  @override
  String get handoutHandIn => 'Os membros podem entregá-lo';

  @override
  String get handoutLock => 'Bloquear uma cópia depois de entregue';

  @override
  String get handoutDone =>
      'Distribuído. O dispositivo de cada membro busca a própria cópia.';

  @override
  String get navMenuHandIn => 'Entregar';

  @override
  String get handoutsHeading => 'Distribuições';

  @override
  String get handoutStateWaiting => 'Aguardando o dispositivo';

  @override
  String get handoutStateNotStarted => 'Não iniciado';

  @override
  String get handoutStateWorking => 'Em andamento';

  @override
  String get handoutStateHandedIn => 'Entregue';

  @override
  String get handoutStateChanged => 'Alterado depois de entregue';

  @override
  String get handoutStateReturned => 'Devolvido';

  @override
  String get handoutReturn => 'Devolver';

  @override
  String get handoutUpdateCopies => 'Atualizar cópias';

  @override
  String get handoutStop => 'Parar de distribuir';

  @override
  String get handoutUpdateNote =>
      'Só os membros que ainda não começaram recebem a nova versão.';

  @override
  String handoutProgress(int done, int total) {
    return '$done de $total entregues';
  }

  @override
  String get serverSignInOrgs => 'Organizações que entram fazendo login';

  @override
  String get serverSignInOrgsHelp =>
      'As pessoas dessas organizações entram como membros assim que entram com a Microsoft.';

  @override
  String get serverSignInOrgsAdd => 'Adicionar minha organização';

  @override
  String get viewerOpenApp => 'Abrir no Openote';

  @override
  String get viewerGetApp => 'Baixar o Openote';

  @override
  String get serverNoViewer =>
      'Este servidor ainda não consegue mostrar cadernos no navegador.';

  @override
  String get serverAddViewer => 'Adicionar visualizador web';

  @override
  String get serverAddViewerTip =>
      'Coloca o visualizador web neste servidor com a mesma conta da Cloudflare. Os cadernos e as pessoas ficam.';

  @override
  String get handoutReview => 'Revisar';

  @override
  String get handoutAfterHandIn => 'feito depois de entregar';

  @override
  String get handoutNotOnDevice =>
      'Esta cópia ainda não está neste dispositivo.';

  @override
  String get handoutNothingLater =>
      'Nada foi adicionado ou alterado desde a entrega.';

  @override
  String get handoutAdded => 'Adicionado';

  @override
  String get handoutEdited => 'Alterado';

  @override
  String get handoutShowOnPage => 'Mostrar na página';

  @override
  String serverWaitingStrip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pessoas esperam para entrar',
      one: '1 pessoa espera para entrar',
    );
    return '$_temp0';
  }

  @override
  String get serverWaitingOpen => 'Ver quem';

  @override
  String get handoutLateMark => 'Depois de entregar';

  @override
  String get handoutEditedLate => 'Editado depois de entregar';

  @override
  String get handoutWasLabel => 'Entregue';

  @override
  String get handoutNowLabel => 'Agora';

  @override
  String get handoutNowGone => 'Não está mais na página';

  @override
  String get serverSignInOrganisation => 'Entrar com sua organização';

  @override
  String get serverSignInCustomTitle => 'O login da sua organização';

  @override
  String get serverSignInCustomHint =>
      'Para Okta, Keycloak, uma universidade e outros';

  @override
  String get serverSignInCustomHelp =>
      'Para Okta, Keycloak, uma universidade ou qualquer outro login OpenID Connect. Quem cuida dele registra o Openote lá como cliente público com PKCE e o endereço de redirecionamento http://localhost (qualquer porta). As pessoas dos domínios abaixo entram como membros assim que fazem login.';

  @override
  String get serverSignInIssuer => 'Endereço de login';

  @override
  String get serverSignInCustomClient =>
      'ID de cliente registrado para o Openote';

  @override
  String get serverSignInCustomDomains => 'Domínios de e-mail que podem entrar';

  @override
  String get shareCopyCode => 'Copiar código';

  @override
  String get shareCopyLink => 'Copiar link';

  @override
  String get shareCopyInvite => 'Copiar convite';

  @override
  String get shareCodeCopied => 'Código copiado';

  @override
  String get shareInviteCopied => 'Convite copiado';

  @override
  String get shareWebOnOpen =>
      'Qualquer pessoa com o link pode lê-lo no navegador. Ela não pode alterá-lo.';

  @override
  String get partBox => 'Caixa';

  @override
  String get partRounded => 'Caixa arredondada';

  @override
  String get partCircle => 'Círculo';

  @override
  String get partDiamond => 'Losango';

  @override
  String get partCell => 'Pilha';

  @override
  String get partBattery => 'Bateria';

  @override
  String get partAc => 'Fonte de corrente alternada';

  @override
  String get partSwitchOpen => 'Interruptor aberto';

  @override
  String get partSwitchClosed => 'Interruptor fechado';

  @override
  String get partResistor => 'Resistor';

  @override
  String get partResistorZigzag => 'Resistor (zigue-zague)';

  @override
  String get partVariableResistor => 'Resistor variável';

  @override
  String get partThermistor => 'Termistor';

  @override
  String get partLdr => 'Fotorresistor';

  @override
  String get partLamp => 'Lâmpada';

  @override
  String get partDiode => 'Diodo';

  @override
  String get partLed => 'LED';

  @override
  String get partCapacitor => 'Capacitor';

  @override
  String get partInductor => 'Indutor';

  @override
  String get partFuse => 'Fusível';

  @override
  String get partMotor => 'Motor';

  @override
  String get partAmmeter => 'Amperímetro';

  @override
  String get partVoltmeter => 'Voltímetro';

  @override
  String get partGround => 'Terra';

  @override
  String get partJunction => 'Nó';

  @override
  String get partAnd => 'E';

  @override
  String get partOr => 'OU';

  @override
  String get partNot => 'NÃO';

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
  String get partConcaveLens => 'Lente côncava';

  @override
  String get partConcaveMirror => 'Espelho côncavo';

  @override
  String get partConvexMirror => 'Espelho convexo';

  @override
  String get partPlaneMirror => 'Espelho plano';

  @override
  String get partMale => 'Homem';

  @override
  String get partMaleCarrier => 'Homem, portador';

  @override
  String get partMaleHas => 'Homem, afetado';

  @override
  String get partFemale => 'Mulher';

  @override
  String get partFemaleCarrier => 'Mulher, portadora';

  @override
  String get partFemaleHas => 'Mulher, afetada';

  @override
  String get partPointIn => 'Incluído';

  @override
  String get partPointOut => 'Não incluído';

  @override
  String get partCommit => 'Commit';

  @override
  String get partMerge => 'Merge';

  @override
  String get partStateStart => 'Início';

  @override
  String get partStateEnd => 'Fim';

  @override
  String get partPerson => 'Pessoa';

  @override
  String get partComputer => 'Computador de mesa';

  @override
  String get partLaptop => 'Notebook';

  @override
  String get partPhone => 'Celular';

  @override
  String get partPrinter => 'Impressora';

  @override
  String get partServer => 'Servidor';

  @override
  String get partRouter => 'Roteador';

  @override
  String get partSwitch => 'Switch';

  @override
  String get partFirewall => 'Firewall';

  @override
  String get partCloud => 'Nuvem';

  @override
  String get flowTurn => 'Rodar';

  @override
  String get flowMoveAll => 'Mover todo o diagrama';

  @override
  String get logicTable => 'Tabela de verdade';

  @override
  String get chartAxisUp => 'Eixo vertical';

  @override
  String get chartAxisAcross => 'Eixo horizontal';

  @override
  String get serverRecoverUse => 'Usar um código de recuperação';

  @override
  String get serverRecoverBody =>
      'Volte a entrar em um servidor quando nenhum dos seus dispositivos consegue. O Openote conecta este dispositivo e o servidor dá a você um novo código de recuperação. O antigo deixa de funcionar.';

  @override
  String get serverRecoverGo => 'Voltar a entrar';

  @override
  String get serverRecoveryNewBody =>
      'Este novo código de recuperação substitui o antigo. O antigo não funciona mais. Guarde-o em um lugar seguro e longe deste dispositivo.';

  @override
  String get serverErrRecoveryCode =>
      'Esse código de recuperação não está certo. Verifique cada caractere.';

  @override
  String get serverNotFinished => 'Não terminado';

  @override
  String get serverContinue => 'Continuar';

  @override
  String get serverNotFinishedRemove => 'Remover';

  @override
  String get serverNotFinishedRemoveTitle => 'Remover este servidor da lista?';

  @override
  String get serverNotFinishedRemoveBody =>
      'O que já foi criado na sua conta de hospedagem fica lá. O Openote só esquece que começou este.';

  @override
  String get serverNotFinishedLost =>
      'Esta configuração não pode continuar neste dispositivo. Os códigos dela não foram guardados. Use o código de recuperação do arquivo que você salvou. Se a configuração nunca chegou tão longe, o servidor está vazio. O que já foi criado na sua conta de hospedagem continua lá.';

  @override
  String get markingTitle => 'Avaliação';

  @override
  String get markingFull => 'Tudo';

  @override
  String get markingHalf => 'Metade';

  @override
  String get markingNone => 'Nada';

  @override
  String get markingTotal => 'Total';

  @override
  String get markingSend => 'Enviar';

  @override
  String get markingSent => 'Enviado';

  @override
  String get markingDraft => 'Rascunho';

  @override
  String get markingQuestion => 'Pergunta';

  @override
  String get markingOutOf => 'de';

  @override
  String get markingMarks => 'Pontos';

  @override
  String get markingWorth => 'Valor';

  @override
  String get markingWorthRemove => 'Remover valor';

  @override
  String get markingSendAll => 'Enviar tudo';

  @override
  String get markingBack => 'Suas notas e comentários chegaram';

  @override
  String get markingNotSent => 'Ainda não enviado';

  @override
  String get markingShow => 'Mostrar';

  @override
  String get feedbackTitle => 'Comentários';

  @override
  String get feedbackEmpty => 'Esta página ainda não tem comentários.';

  @override
  String get feedbackNote => 'Nota';

  @override
  String get feedbackAdd => 'Adicionar';

  @override
  String get feedbackWords => 'Palavras';

  @override
  String get feedbackInstead => 'Usar no lugar';

  @override
  String get feedbackUse => 'Usar isto';

  @override
  String get feedbackUsed => 'Usado';

  @override
  String get feedbackOpen => 'Aberto';

  @override
  String get feedbackResubmit => 'Reenviar';

  @override
  String get decisionPending => 'Pendente';

  @override
  String get decisionApproved => 'Aprovado';

  @override
  String get decisionChanges => 'Mudanças necessárias';

  @override
  String get decisionRejected => 'Rejeitado';

  @override
  String get handoutShownAsHandedIn =>
      'Mostrada como foi entregue. Não pode ser alterada aqui.';

  @override
  String get markingNext => 'Próxima';

  @override
  String get markingOf => 'de';

  @override
  String get feedbackDone => 'Feito';

  @override
  String get markingWaiting => 'Aguardando envio';

  @override
  String get viewerMissingTitle => 'Não foi possível obter o visualizador web';

  @override
  String get viewerMissingBody =>
      'Sem ele, os links de compartilhamento não abrem no navegador. Você pode adicioná-lo mais tarde em Servidor. Continuar sem ele?';

  @override
  String get viewerMissingGoOn => 'Continuar sem ele';

  @override
  String get cfSignOut => 'Sair';

  @override
  String get cfErrNoBrowser =>
      'O Openote não conseguiu abrir um navegador neste dispositivo. Configure e atualize os servidores a partir de um computador.';

  @override
  String get serverErrBroken =>
      'O servidor teve um problema e não respondeu corretamente. Tente de novo mais tarde.';

  @override
  String serverErrDetails(String said) {
    return 'Detalhes: $said';
  }

  @override
  String get serverUpdatesCheckFailed =>
      'O servidor não conseguiu procurar uma versão mais recente. Tente de novo mais tarde.';

  @override
  String get shareWebNoViewer =>
      'Este servidor ainda não tem o visualizador web, então estes links só abrem no Openote.';

  @override
  String viewerOpenTitle(String what) {
    return 'Abrir “$what”';
  }

  @override
  String get viewerOpen => 'Abrir';

  @override
  String shareWatching(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pessoas abriram no navegador',
      one: '1 pessoa abriu no navegador',
    );
    return '$_temp0';
  }

  @override
  String get shareNoLink => 'Ainda não há link';

  @override
  String get shareMakeLink => 'Criar link';

  @override
  String get shareAnyoneWithLink => 'Qualquer pessoa com o link pode';

  @override
  String get shareMoreOptions => 'Mais opções';

  @override
  String get shareFewerOptions => 'Menos opções';

  @override
  String get shareReadOut => 'Código para ler em voz alta';

  @override
  String get shareAddPeople => 'Adicionar pessoas por nome ou e-mail';

  @override
  String get shareFindNone =>
      'Ninguém neste servidor corresponde. Podem entrar com o link.';

  @override
  String get shareAdd => 'Adicionar';

  @override
  String shareAddedToast(String name) {
    return '$name adicionado(a)';
  }

  @override
  String get serverNewShared => 'Novo';

  @override
  String serverSharedBy(String name) {
    return 'Compartilhado por $name';
  }

  @override
  String get shareFindOld =>
      'Este servidor precisa de uma atualização para encontrar pessoas. Atualize-o em Servidores.';

  @override
  String get shareAddAs => 'Adicionar como';

  @override
  String get arrowManyToMany => 'Muitos para muitos';

  @override
  String get arrowExactlyOne => 'Exatamente um';

  @override
  String get arrowZeroOrOne => 'Zero ou um';

  @override
  String get arrowOneOrMany => 'Um ou muitos';

  @override
  String get arrowZeroOrMany => 'Zero ou muitos';

  @override
  String get arrowStart => 'Início';

  @override
  String get arrowEnd => 'Fim';

  @override
  String get arrowSwap => 'Trocar as pontas';

  @override
  String get arrowInheritance => 'Herança';

  @override
  String get arrowRealisation => 'Realização';

  @override
  String get arrowAssociation => 'Associação';

  @override
  String get arrowDirected => 'Associação dirigida';

  @override
  String get arrowDependency => 'Dependência';

  @override
  String get arrowAggregation => 'Agregação';

  @override
  String get arrowComposition => 'Composição';

  @override
  String get arrowCall => 'Chamada';

  @override
  String get arrowSignal => 'Sinal';

  @override
  String get arrowReply => 'Resposta';

  @override
  String get arrowLost => 'Mensagem perdida';

  @override
  String get arrowMessage => 'Mensagem';

  @override
  String get arrowDot => 'Ponto';

  @override
  String get partPointOn => 'Continua sem fim';

  @override
  String get numberLineStep => 'Passo';

  @override
  String get layoutStartWith => 'Começar com';

  @override
  String get layoutBlank => 'Em branco';

  @override
  String get layoutBlankLine => 'Uma seção vazia';

  @override
  String get layoutClass => 'Turma';

  @override
  String get layoutProject => 'Projeto';

  @override
  String get layoutSecLessons => 'Aulas';

  @override
  String get layoutSecHomework => 'Tarefas de casa';

  @override
  String get layoutSecRevision => 'Revisão';

  @override
  String get layoutSecNotes => 'Notas';

  @override
  String get layoutSecTasks => 'Tarefas';

  @override
  String get layoutSecDecisions => 'Decisões';

  @override
  String get layoutClassTeamLine => 'Cada membro tem o próprio “Meu trabalho”';

  @override
  String get layoutProjectTeamLine => 'Todos trabalham juntos';

  @override
  String get layoutBlankTeamLine => 'Como este servidor costuma fazer';

  @override
  String get classFoundTitle => 'Caderno de turma';

  @override
  String get classFoundParts =>
      'Encontrado: biblioteca de conteúdo · espaço de colaboração · só professores';

  @override
  String classFoundStudents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pastas de alunos',
      one: '1 pasta de aluno',
      zero: 'Nenhuma pasta de aluno',
    );
    return '$_temp0';
  }

  @override
  String get classFoundNote =>
      'Chega como um só caderno. As pastas dos alunos ficam como grupos.';

  @override
  String get teamLeadsOnly => 'Só responsáveis';

  @override
  String get sendClassTitle => 'Enviar para uma equipe';

  @override
  String get sendClassTeam => 'Equipe';

  @override
  String get sendClassNotJoined => 'Ainda não entrou';

  @override
  String get sendClassSend => 'Enviar';

  @override
  String get sendClassWorking => 'Enviando';

  @override
  String get sendClassDone => 'Enviado';

  @override
  String get sendClassStopped => 'Parou. Envie de novo para continuar.';

  @override
  String get sendClassNote =>
      'Só esse aluno e os responsáveis veem o trabalho dele.';

  @override
  String get layoutSaveTitle => 'Salvar como modelo';

  @override
  String get layoutForEveryone => 'Para todos';

  @override
  String get layoutNameHint => 'Nome do modelo';

  @override
  String get layoutSaveButton => 'Salvar';

  @override
  String get rayMeasures => 'Medidas';

  @override
  String get rayReal => 'Real';

  @override
  String get rayVirtual => 'Virtual';

  @override
  String get panelMove => 'Mover';

  @override
  String get panelEdgeLeft => 'Esquerda';

  @override
  String get panelEdgeRight => 'Direita';

  @override
  String get panelEdgeBottom => 'Embaixo';

  @override
  String get viewerZoomIn => 'Ampliar';

  @override
  String get viewerZoomOut => 'Reduzir';

  @override
  String get viewerPrevious => 'Anterior';

  @override
  String get partGateIn => 'Entrada';

  @override
  String get partGateOut => 'Saída';

  @override
  String get nbNameLabel => 'Nome';

  @override
  String get importNotebookTitle => 'Importar um caderno';

  @override
  String get importWhere => 'Onde ele está agora?';

  @override
  String get importFromApp => 'De outro aplicativo';

  @override
  String get importFromOpenote => 'Do Openote';

  @override
  String get importOneNoteLine =>
      'Cole um link, use um arquivo exportado ou entre na conta.';

  @override
  String get importMarkdownLine =>
      'Anotações que você guarda como arquivos .md.';

  @override
  String get importFolderLine =>
      'Uma pasta de caderno neste dispositivo ou na sua nuvem.';

  @override
  String get importCopyLine =>
      'Um arquivo do Openote que alguém enviou a você.';

  @override
  String get importBackupLine => 'Recupere um caderno de um backup.';

  @override
  String get importGitLine => 'Baixe um caderno guardado no git.';

  @override
  String get oneNoteLinkIntro =>
      'Cole o link de um caderno do OneNote. Ninguém precisa entrar na conta.';

  @override
  String get oneNoteLinkLabel => 'Link do OneNote';

  @override
  String get oneNoteStepsTitle => 'Pegue o link no OneNote';

  @override
  String get oneNoteStepShare => 'Abra o caderno e escolha Compartilhar.';

  @override
  String get oneNoteStepAnyone =>
      'Escolha “Qualquer pessoa com o link pode exibir”.';

  @override
  String get oneNoteStepCopy => 'Copie o link e cole-o aqui.';

  @override
  String get oneNoteImportThis => 'Importar este caderno';

  @override
  String get oneNoteOtherWays => 'Outras formas';

  @override
  String get oneNoteImportingTitle => 'Importando do OneNote';

  @override
  String get linkNothingAdded => 'Nada foi adicionado aos seus cadernos.';

  @override
  String linkPercent(int percent) {
    return '$percent%';
  }

  @override
  String get shareEndsNever => 'Nunca termina';

  @override
  String shareEndsMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Termina em $count minutos',
      one: 'Termina em 1 minuto',
    );
    return '$_temp0';
  }

  @override
  String shareEndsHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Termina em $count horas',
      one: 'Termina em 1 hora',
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
  String get shareEnds1d => '1 dia';

  @override
  String get shareEnds1w => '1 semana';

  @override
  String get shareEnds1mo => '1 mês';

  @override
  String get shareEndsPick => 'Escolher uma data';

  @override
  String get shareNoPasscode => 'Sem senha de acesso';

  @override
  String get sharePasscodeOn => 'Senha de acesso ativada';

  @override
  String get sharePasscodeTitle => 'Senha de acesso';

  @override
  String get sharePasscodeHint =>
      'Quem tem o link e a senha de acesso entra sem pedir.';

  @override
  String get sharePasscodeNew => 'Nova senha de acesso';

  @override
  String get sharePasscodeNewTip =>
      'A senha de acesso antiga deixa de funcionar, e os navegadores que a usaram também.';

  @override
  String get sharePasscodeCopied => 'Senha de acesso copiada';

  @override
  String sharePasscodeLine(String code) {
    return 'Senha de acesso: $code';
  }

  @override
  String get passcodeLabel => 'Senha de acesso';

  @override
  String get passcodeWrong => 'Essa senha de acesso não está certa.';

  @override
  String get passcodeLocked => 'Muitas tentativas. Tente de novo em uma hora.';

  @override
  String get viewerEnded =>
      'Este link terminou. Peça um novo a quem o compartilhou.';

  @override
  String get nbdPartPictures => 'Imagens e arquivos';

  @override
  String get nbdPartPicturesTip =>
      'Imagens, PDFs e outros arquivos que você adicionou';

  @override
  String get nbdPartDrawings => 'Desenhos';

  @override
  String get nbdPartDrawingsTip =>
      'Cada salvamento dos seus desenhos com caneta';

  @override
  String get nbdPartGit => 'Histórico do Git';

  @override
  String get nbdPartGitTip => 'Uma pasta do Git dentro da pasta do caderno';

  @override
  String get nbdLargestFiles => 'Maiores arquivos';

  @override
  String get lfTitle => 'Maiores arquivos';

  @override
  String get lfAll => 'Todos';

  @override
  String get lfDrawings => 'Desenhos';

  @override
  String get lfPictures => 'Imagens';

  @override
  String get lfFiles => 'Arquivos';

  @override
  String lfTotal(String size) {
    return '$size em arquivos';
  }

  @override
  String get lfEmpty => 'Não há nada aqui.';

  @override
  String get lfBin => 'Na lixeira';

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
  String get lfEarlier => 'Salvamentos anteriores de desenhos';

  @override
  String get lfEarlierNote =>
      'Nenhuma página mostra isso agora. São mantidos para versões anteriores e para a sincronização.';

  @override
  String get lfUnused => 'Em nenhuma página';

  @override
  String get lfUnusedNote =>
      'Nenhuma página mostra isso. Arquivos com menos de 14 dias são mantidos, caso uma página ainda esteja chegando.';

  @override
  String lfSaves(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count salvamentos',
      one: '1 salvamento',
    );
    return '$_temp0';
  }

  @override
  String lfDrawingSaves(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count salvamentos de desenhos',
      one: '1 salvamento de desenhos',
    );
    return '$_temp0';
  }

  @override
  String lfPictureCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count imagens',
      one: '1 imagem',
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
      other: '$count arquivos',
      one: '1 arquivo',
    );
    return '$_temp0';
  }

  @override
  String get lfDelete => 'Excluir';

  @override
  String get lfShowFiles => 'Mostrar arquivos';

  @override
  String get lfHideFiles => 'Ocultar arquivos';

  @override
  String get lfOnePdf => 'PDF';

  @override
  String get lfOnePicture => 'Imagem';

  @override
  String get lfOneFile => 'Arquivo';

  @override
  String get lfDeleteTitle => 'Excluir este arquivo?';

  @override
  String lfDeleteWhat(String size) {
    return 'Isto exclui $size para sempre.';
  }

  @override
  String lfDeleteFromPages(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ele sai das $count páginas que o mostram ($names).',
      one: 'Ele sai da página que o mostra ($names).',
    );
    return '$_temp0';
  }

  @override
  String get lfDeleteHistory =>
      'As versões anteriores dessas páginas não poderão mais mostrá-lo.';

  @override
  String get lfDeleteShared =>
      'Este caderno é compartilhado, então é excluído para todos que o compartilham.';

  @override
  String get lfDeleteServer =>
      'O servidor para de contá-lo na hora e apaga sua cópia em até 30 dias.';

  @override
  String get lfDeleteNoUndo => 'Isto não pode ser desfeito.';

  @override
  String get lfDeleteRefused =>
      'Não excluído. O texto de uma página cita este arquivo, então ele fica.';

  @override
  String get lfEarlierTitle => 'Excluir salvamentos anteriores?';

  @override
  String lfEarlierBody(String size) {
    return 'Isto exclui $size de salvamentos anteriores de desenhos que nenhuma página mostra. Seus desenhos continuam como estão. Os salvamentos dos últimos 14 dias são mantidos. As versões anteriores de uma página não poderão mais mostrar seus desenhos mais antigos.';
  }

  @override
  String get lfEarlierNone =>
      'Nenhum salvamento anterior é antigo o bastante para excluir ainda.';

  @override
  String get lfDeleteNothing => 'Nada foi excluído.';

  @override
  String lfDeleted(String size) {
    return 'Excluído. $size liberados neste dispositivo.';
  }

  @override
  String lfDeletedStuck(String size) {
    return 'Excluído. $size liberados, mas outro programa está usando alguns arquivos, então eles ficam por enquanto.';
  }

  @override
  String get lfGoTo => 'Ir até lá';

  @override
  String get lfOneDrawing => 'Desenho';

  @override
  String get lfEarlierThis => 'Salvamentos anteriores desta página';

  @override
  String get lfOpenBin => 'Abrir lixeira';

  @override
  String lfEarlierPageBody(String size) {
    return 'Isto exclui para sempre $size de salvamentos anteriores desta página. O desenho na página continua como está.';
  }

  @override
  String nbdFreeUpGain(String size) {
    return 'Deve liberar cerca de $size.';
  }

  @override
  String get serversAddButton => 'Adicionar um servidor';

  @override
  String get serversMakeOwn => 'Criar o meu';

  @override
  String get serversMakeOwnHint => 'Configurar um novo servidor';

  @override
  String get serversJoinHint => 'Alguém enviou um para você';

  @override
  String get serversRecover => 'Recuperar um servidor';

  @override
  String get serversRecoverHint =>
      'Voltar a entrar ou terminar uma configuração';

  @override
  String get serversRecoverCodeTitle => 'Um código de recuperação';

  @override
  String get serversRecoverCodeHint =>
      'Volte a entrar quando nenhum dos seus dispositivos conseguir';

  @override
  String get serversRecoverWaitingTitle =>
      'Um servidor esperando a configuração';

  @override
  String get serversRecoverWaitingHint =>
      'Você tem o endereço e um código de configuração. Use-os para terminar a configuração ou restaurar um arquivo.';

  @override
  String get serverSignInHeading => 'Como as pessoas entram';

  @override
  String get serverSafetyHeading => 'Segurança';

  @override
  String get serversMore => 'Mais';

  @override
  String get serverPageOverview => 'Visão geral';

  @override
  String get serverOverviewUpdateReady => 'Atualização pronta';

  @override
  String serverOverviewNeeds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count coisas precisam de você',
      one: '1 coisa precisa de você',
    );
    return '$_temp0';
  }

  @override
  String get serverOverviewAllWell => 'Tudo certo';

  @override
  String get serverOverviewWell => 'Em ordem';

  @override
  String get serverPeopleSearchHint => 'Buscar por nome ou e-mail';

  @override
  String get serverPeopleNone => 'Ninguém corresponde.';

  @override
  String get serverPeopleAllRoles => 'Todos';

  @override
  String get serverErrNotAllowed =>
      'Esta conta não pode fazer isso neste servidor.';

  @override
  String get serverErrLimit =>
      'Você atingiu o máximo que este servidor permite a uma pessoa. Pergunte a um admin.';

  @override
  String get serverErrSignedOut =>
      'O Openote não conseguiu entrar no servidor. Feche esta janela e abra de novo.';

  @override
  String get serverErrPaused =>
      'Seu acesso a este servidor está pausado. Pergunte a um administrador.';

  @override
  String get serverErrDeviceOut =>
      'Este dispositivo foi desconectado do servidor. Entre de novo para usá-lo.';

  @override
  String get serverErrUpdating =>
      'O servidor está atualizando. Tente de novo em um minuto.';

  @override
  String get serverErrTooBig => 'Isso é mais do que este servidor permite.';

  @override
  String get serverRunsOn => 'Roda em';

  @override
  String get serverWebTitle => 'Gerenciar no navegador';

  @override
  String serverWebHint(String address) {
    return 'Entre em $address';
  }

  @override
  String get serverWebOpenTip => 'Abre o navegador já conectado';

  @override
  String get serverWebSignedIn => 'Navegadores conectados';

  @override
  String get serverWebThis => 'Este navegador';

  @override
  String get panelTitle => 'Gerenciar este servidor';

  @override
  String get panelCode => 'Código de “Adicionar dispositivo”';

  @override
  String get panelCodeWrong =>
      'Este código não funciona. Crie um novo no Openote.';

  @override
  String get panelLinkUsed =>
      'Este link já foi usado ou é antigo demais. Pressione “Abrir” de novo no Openote.';

  @override
  String get panelOff =>
      'O gerenciamento no navegador está desativado. Um administrador pode ativá-lo no Openote.';

  @override
  String get panelNotAdmin => 'Você não pode gerenciar este servidor.';

  @override
  String get panelEnded => 'Você saiu.';

  @override
  String get serverErrAppOnly => 'Faça isso no aplicativo Openote.';

  @override
  String get serverActInBrowser => 'Num navegador';

  @override
  String serverActWebIn(String who) {
    return '$who iniciou sessão para gerir o servidor';
  }

  @override
  String serverActWebOut(String who) {
    return '$who terminou a sessão';
  }

  @override
  String get serverRoles => 'Funções';

  @override
  String get roleNew => 'Nova função';

  @override
  String get roleManager => 'Gestor';

  @override
  String get roleGuest => 'Convidado';

  @override
  String get roleCan => 'Pode';

  @override
  String get roleOpens => 'Abre';

  @override
  String get roleAddCollection => 'Adicionar coleção';

  @override
  String get roleNoCollections => 'As coleções são criadas em Cadernos.';

  @override
  String get roleOwnNote =>
      'O caderno próprio de alguém só abre depois que a pessoa concordar.';

  @override
  String get roleEverything => 'Pode fazer tudo';

  @override
  String get roleNewGet => 'Função das pessoas novas';

  @override
  String get roleAnyoneElse => 'Qualquer outra pessoa';

  @override
  String get roleAddAddress => 'Adicionar domínio de e-mail';

  @override
  String get roleAfterAt => 'O que vem depois do @';

  @override
  String get roleAddressNote =>
      'O e-mail conta quando alguém entra pela primeira vez fazendo login.';

  @override
  String get roleCopy => 'Copiar função';

  @override
  String get roleDelete => 'Excluir função';

  @override
  String get roleNameHint => 'Nome da função';

  @override
  String get roleMakeNotebooks => 'Criar cadernos';

  @override
  String get roleShareNotebooks => 'Compartilhar cadernos';

  @override
  String get roleMakeTeams => 'Criar equipes';

  @override
  String get roleRunTeams => 'Gerir todas as equipes';

  @override
  String get roleRunTeamsTip =>
      'Renomear equipes e escolher quem está nelas. Os cadernos continuam fechados';

  @override
  String get roleArrange => 'Organizar coleções';

  @override
  String get roleLayouts => 'Criar modelos para todos';

  @override
  String get roleSeePeople => 'Encontrar qualquer pessoa pelo nome';

  @override
  String get roleLetIn => 'Deixar entrar nas equipes';

  @override
  String get roleManagePeople => 'Cuidar das pessoas';

  @override
  String get roleManagePeopleTip =>
      'Ver e-mails e suspender pessoas. Criar códigos para entrar como elas, o que abre os cadernos delas';

  @override
  String get roleActivity => 'Ver a atividade';

  @override
  String get roleMemberPages => 'Escrever nas páginas dos membros';

  @override
  String get roleErrTaken => 'Outra função tem esse nome.';

  @override
  String get roleErrInUse =>
      'Pessoas novas recebem esta função. Escolha outra para elas primeiro.';

  @override
  String get roleErrAddress =>
      'Isso não é o final de um e-mail. Digite como school.edu.';

  @override
  String get roleErrOutranked =>
      'Essa pessoa pode fazer mais do que você aqui. Um administrador precisa fazer isso.';

  @override
  String get roleErrOpens =>
      'Uma função abre essa coleção. Só um administrador pode colocar algo nela.';

  @override
  String get serverApprovalRoles => 'Alterar funções';

  @override
  String get shareAddPeopleRoles => 'Adicionar pessoas ou funções';

  @override
  String get shareRoleTag => 'Função';

  @override
  String get shareByCollection => 'Pela coleção';

  @override
  String rolePeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pessoas',
      one: '1 pessoa',
      zero: 'Ninguém',
    );
    return '$_temp0';
  }

  @override
  String roleDeleteTitle(String name) {
    return 'Excluir “$name”?';
  }

  @override
  String get roleDeleteBody =>
      'Todos continuam neste servidor. O que só esta função abria é fechado para eles.';

  @override
  String roleFrom(String role) {
    return 'Por $role';
  }

  @override
  String serverActRoles(String who) {
    return '$who alterou as funções';
  }

  @override
  String serverActAgree(String who) {
    return '$who mudou quais funções abrem seu caderno';
  }

  @override
  String get serverNoOneWaiting => 'Ninguém está esperando.';

  @override
  String get passkeysTitle => 'Chaves de acesso';

  @override
  String get passkeyAdd => 'Adicionar chave de acesso';

  @override
  String get passkeyAddTip => 'Permite entrar e aprova mudanças importantes';

  @override
  String get passkeyUse => 'Usar chave de acesso';

  @override
  String get passkeyNeeded =>
      'Para fazer isso, adicione uma chave de acesso em Conta.';

  @override
  String get passkeyNeedsCode =>
      'Entre com um novo código para adicionar uma chave de acesso.';

  @override
  String get passkeyNotUsed =>
      'Nada mudou. Tente de novo ou faça isso no aplicativo Openote.';

  @override
  String get passkeySignInNot =>
      'A chave de acesso não foi usada. Tente de novo ou use um código.';

  @override
  String get passkeyPress => 'Ela confirma que é você.';

  @override
  String get passkeyOffer =>
      'Mudanças importantes precisam de uma chave de acesso. Ela usa sua digital, seu rosto ou seu PIN.';

  @override
  String get passkeyKnown => 'Este dispositivo já tem uma chave de acesso.';

  @override
  String get passkeysNotHere =>
      'As chaves de acesso não funcionam aqui. Faça mudanças importantes no aplicativo Openote.';

  @override
  String get passkeyUnknown => 'Esta chave de acesso não funciona aqui.';

  @override
  String serverActPasskeyAdd(String who) {
    return '$who adicionou uma chave de acesso';
  }

  @override
  String serverActPasskeyRemove(String who) {
    return '$who removeu uma chave de acesso';
  }

  @override
  String get serverApprovalSigninCustom => 'Alterar o login da sua organização';

  @override
  String get serverApprovalSigninCustomOff =>
      'Desativar o login da sua organização';

  @override
  String get serverApprovalSigninOrgs =>
      'Alterar quais organizações entram fazendo login';

  @override
  String get serverActSomeone => 'Alguém';

  @override
  String serverActAbout(String about, String when) {
    return '$about · $when';
  }

  @override
  String serverActShare(String who) {
    return '$who compartilhou um caderno';
  }

  @override
  String serverActShareChange(String who) {
    return '$who alterou o que alguém pode fazer em um caderno';
  }

  @override
  String serverActShareRemove(String who) {
    return '$who tirou um caderno de alguém';
  }

  @override
  String serverActShareStop(String who) {
    return '$who parou de compartilhar um caderno';
  }

  @override
  String serverActAccess(String who) {
    return '$who alterou quem pode abrir um caderno';
  }

  @override
  String serverActDiscover(String who) {
    return '$who alterou quem pode encontrar um caderno';
  }

  @override
  String serverActWebOn(String who) {
    return '$who permitiu abrir um caderno no navegador';
  }

  @override
  String serverActWebOff(String who) {
    return '$who impediu abrir um caderno no navegador';
  }

  @override
  String serverActLinkEnds(String who) {
    return '$who alterou quando um link expira';
  }

  @override
  String serverActLinkPasscode(String who) {
    return '$who alterou a senha de acesso de um link';
  }

  @override
  String get serverActLinkBlocked =>
      'Um link foi bloqueado depois de senhas de acesso erradas demais';

  @override
  String get serverActLinkViewed =>
      'O link de um caderno foi aberto pela primeira vez em um navegador';

  @override
  String serverActNotebookRename(String who) {
    return '$who renomeou um caderno';
  }

  @override
  String serverActNotebookArchive(String who) {
    return '$who arquivou um caderno';
  }

  @override
  String serverActNotebookBack(String who) {
    return '$who trouxe um caderno de volta';
  }

  @override
  String serverActNotebookMove(String who) {
    return '$who moveu um caderno para outra coleção';
  }

  @override
  String serverActTeamMove(String who) {
    return '$who moveu uma equipe para outra coleção';
  }

  @override
  String serverActTeamCreate(String who) {
    return '$who criou uma equipe';
  }

  @override
  String serverActTeamChange(String who) {
    return '$who alterou os detalhes de uma equipe';
  }

  @override
  String serverActTeamArchive(String who) {
    return '$who arquivou uma equipe';
  }

  @override
  String serverActTeamBack(String who) {
    return '$who trouxe uma equipe de volta';
  }

  @override
  String serverActTeamDelete(String who) {
    return '$who excluiu uma equipe';
  }

  @override
  String serverActTeamHandover(String who) {
    return '$who passou uma equipe para outra pessoa';
  }

  @override
  String serverActTeamAdd(String who) {
    return '$who adicionou alguém a uma equipe';
  }

  @override
  String serverActTeamRole(String who) {
    return '$who alterou a função de alguém em uma equipe';
  }

  @override
  String serverActTeamRemove(String who) {
    return '$who removeu alguém de uma equipe';
  }

  @override
  String serverActTeamLeave(String who) {
    return '$who saiu de uma equipe';
  }

  @override
  String serverActCollectionCreate(String who) {
    return '$who criou uma coleção';
  }

  @override
  String serverActCollectionChange(String who) {
    return '$who alterou uma coleção';
  }

  @override
  String serverActCollectionDelete(String who) {
    return '$who excluiu uma coleção';
  }

  @override
  String serverActRename(String who) {
    return '$who mudou o próprio nome';
  }

  @override
  String serverActJoinAsk(String who) {
    return '$who pediu para entrar';
  }

  @override
  String serverActJoinDecline(String who) {
    return '$who recusou alguém que pediu para entrar';
  }

  @override
  String serverActCodePause(String who) {
    return '$who pausou um código';
  }

  @override
  String serverActCodeResume(String who) {
    return '$who reativou um código';
  }

  @override
  String serverActCodePerson(String who) {
    return '$who criou um código de login para alguém';
  }

  @override
  String serverActCodeDevice(String who) {
    return '$who criou um código para adicionar um dispositivo';
  }

  @override
  String serverActPropose(String who) {
    return '$who pediu a outro administrador para concordar com uma alteração';
  }

  @override
  String serverActWithdraw(String who) {
    return '$who retirou um pedido';
  }

  @override
  String serverActRequestFailed(String who) {
    return '$who concordou com um pedido mas não deu certo';
  }

  @override
  String serverActSetup(String who) {
    return '$who configurou o servidor';
  }

  @override
  String get serverActRecovery => 'O código de recuperação foi usado';

  @override
  String get serverActFromArchive =>
      'O servidor foi restaurado de uma cópia completa';

  @override
  String get serverActLogKept =>
      'Este registro foi mantido quando o servidor voltou no tempo';

  @override
  String get serverActLogNotKept =>
      'Parte deste registro se perdeu quando o servidor voltou no tempo';

  @override
  String serverActUpdateStart(String who) {
    return '$who iniciou uma atualização do servidor';
  }

  @override
  String serverActUpdateAuto(String who) {
    return '$who alterou as atualizações automáticas';
  }

  @override
  String serverActUpdated(String version) {
    return 'O servidor foi atualizado para a versão $version';
  }

  @override
  String get serverActUpdateFailed =>
      'Uma atualização do servidor não deu certo';

  @override
  String serverActRestoreFailed(String who) {
    return '$who tentou restaurar um backup mas não deu certo';
  }

  @override
  String serverActSignedIn(String who) {
    return '$who fez login';
  }

  @override
  String serverActSignedInNew(String who) {
    return '$who entrou fazendo login';
  }

  @override
  String serverActSigninLink(String who) {
    return '$who adicionou uma forma de login';
  }

  @override
  String serverActSigninUnlink(String who) {
    return '$who removeu uma forma de login';
  }

  @override
  String serverActSigninCustom(String who) {
    return '$who alterou o login da organização';
  }

  @override
  String serverActSigninCustomOff(String who) {
    return '$who desativou o login da organização';
  }

  @override
  String serverActSigninOrgs(String who) {
    return '$who alterou quais organizações entram fazendo login';
  }

  @override
  String serverBackupFirst(String time) {
    return 'A primeira cópia de segurança roda às $time.';
  }

  @override
  String get serverInviteHeading => 'Convidar pessoas';

  @override
  String serverOverviewPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pessoas',
      one: 'Pessoa',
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
    return 'O servidor está limitando as solicitações. Tente de novo em $_temp0.';
  }

  @override
  String serverErrBusyHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours horas',
      one: '1 hora',
    );
    return 'O servidor está limitando as solicitações. Tente de novo em $_temp0.';
  }

  @override
  String get serverSignInOrgsNone => 'Nenhuma ainda';

  @override
  String get serverSignInOrgsById => 'Adicionar por ID';

  @override
  String get serverSignInOrgsIdLabel => 'ID do diretório';

  @override
  String get serverSignInOrgsNameLabel => 'Nome, se quiser';

  @override
  String get serverSignInOrgsRemove => 'Remover';

  @override
  String get serverSignInApp => 'Seu próprio app do Google ou da Microsoft';

  @override
  String get serverSignInAppOff => 'Não configurado';

  @override
  String get serverSignInOrgsAddId => 'Adicionar';

  @override
  String serverTimeIn(String time, String place) {
    return '$time, horário de $place';
  }

  @override
  String get dkThrough => 'Acessível por';

  @override
  String get dkThroughCloudflareHint => 'Em um endereço web seu na Cloudflare';

  @override
  String get dkThroughTailscaleHint =>
      'Em um endereço do Tailscale. Você precisa de uma conta do Tailscale.';

  @override
  String get tsTitle => 'Conecte sua conta do Tailscale';

  @override
  String get tsBody =>
      'Entre no Tailscale pelo navegador. Use a sua própria conta e não uma do trabalho ou de uma universidade.';

  @override
  String get tsSignIn => 'Entrar com o Tailscale';

  @override
  String get tsGetting => 'Baixando o servidor e o Tailscale';

  @override
  String get tsWaiting => 'Aguardando o navegador';

  @override
  String tsApproval(String device) {
    return 'Esta rede do Tailscale aprova cada novo dispositivo. Aprove $device lá. Esta tela continua sozinha.';
  }

  @override
  String get tsOpen => 'Abrir o Tailscale';

  @override
  String tsSignedIn(String network) {
    return 'Conectado a $network';
  }

  @override
  String get tsPublicTitle => 'O que se torna público';

  @override
  String get tsPublicBody =>
      'Qualquer pessoa pode abrir este endereço, mas só entra quem você convidar. Nada mais neste dispositivo fica acessível. O endereço também aparece em listas públicas de sites seguros.';

  @override
  String get tsPlan =>
      'Isto usa o Tailscale Funnel. O Tailscale ainda o considera beta e limita a velocidade. O plano Personal é só para uso não comercial.';

  @override
  String get tsMakePublic => 'Tornar público';

  @override
  String get tsAllow =>
      'Permita o Funnel na página do navegador. Só um proprietário ou administrador da rede pode. Esta tela continua sozinha.';

  @override
  String get tsErrNoPage =>
      'Esta rede do Tailscale não permite endereços públicos. Peça ao administrador para ativar o Funnel ou use outra conta.';

  @override
  String get tsErrOpen =>
      'O Tailscale não conseguiu tornar o endereço público. Nada mais foi aberto.';

  @override
  String get tsWorkingNote =>
      'Um endereço novo pode levar até 10 minutos para funcionar.';

  @override
  String get tsEndsTitle => 'Mantenha-o acessível';

  @override
  String tsEndsBody(String device, String date) {
    return 'O Tailscale vai desconectar o servidor em $date. No menu ao lado de $device, escolha “Disable key expiry”.';
  }
}
