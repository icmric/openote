// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class LPt extends L {
  LPt([String locale = 'pt']) : super(locale);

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
  String get barBlankOut => 'Ocultar a seleção';

  @override
  String get barBlankOutNeedsSelection =>
      'Selecione antes as palavras que quer ocultar.';

  @override
  String get barBold => 'Negrito  (Ctrl+B)';

  @override
  String get barBulletList => 'Lista com marcadores';

  @override
  String get barCheckbox => 'Caixa de seleção';

  @override
  String get barClickIntoTextBox => 'Clique numa caixa de texto';

  @override
  String get barDefinitionCard => 'Cartão de definição';

  @override
  String get barDueDateChange => 'Mudar o prazo…';

  @override
  String get barDueDateClear => 'Tirar o prazo';

  @override
  String get barDueDatePickerConfirm => 'Definir';

  @override
  String get barDueDatePickerTitle => 'Prazo';

  @override
  String get barDueDateSet => 'Prazo…';

  @override
  String get barEquationBadge => 'Equação';

  @override
  String get barEraserSplit => 'Corta os traços onde você esfrega';

  @override
  String get barEraserWhole => 'Apaga o traço inteiro que você tocar';

  @override
  String get barEscWhenDone => 'Esc quando terminar';

  @override
  String get barExport => 'Exportar';

  @override
  String get barExportCanvas => 'Para o Obsidian Canvas (.canvas)';

  @override
  String get barExportInk => 'Só o desenho (.inkml)';

  @override
  String get barExportMarkdown => 'Markdown (.md)';

  @override
  String get barExportNotebook =>
      'Salvar o caderno inteiro como pastas e arquivos…';

  @override
  String get barExportNotebookBusy => 'Salvando o caderno…';

  @override
  String barExportPageProgress(int done, int total) {
    return 'Página $done de $total…';
  }

  @override
  String get barExportPdf => 'PDF (.pdf)';

  @override
  String get barExportPdfPicture => 'PDF — imagem da página';

  @override
  String get barExportPrint => 'Imprimir…';

  @override
  String get barExportTip => 'Exportar a página…';

  @override
  String barExportedTo(String path) {
    return 'Exportado para $path';
  }

  @override
  String get barFindOnPage => 'Procurar na página';

  @override
  String get barFindOnPageTip => 'Procurar na página  (Ctrl+F)';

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
  String get barInkDefaultColour => 'Tinta predefinida — acompanha a página';

  @override
  String get barInkHighlighterColourTitle => 'Cor do marcador';

  @override
  String get barInkMoreColours => 'Mais cores…';

  @override
  String get barInkPickColour => 'Obter uma cor da página';

  @override
  String get barInkPickingHint =>
      'Clique em algo na página para usar a sua cor';

  @override
  String get barInlineCode => 'Código no texto';

  @override
  String get barItalic => 'Itálico  (Ctrl+I)';

  @override
  String get barLassoHint =>
      'Contorne o traço para selecioná-lo — depois arraste ou apague';

  @override
  String get barMakeCardFromLine => 'Transformar esta linha num cartão';

  @override
  String get barNewCard => 'Novo cartão';

  @override
  String get barNumberedList => 'Lista numerada';

  @override
  String get barOpenStudyPanel => 'Abrir o painel de estudo';

  @override
  String get barPageOverview => 'Vista geral da página';

  @override
  String get barPenProximity =>
      'Aproximar a caneta da página muda para traço.\nSe escolher outra ferramenta com a caneta por perto, ela fica\naté a caneta se afastar e voltar. A ponta traseira da caneta (ou\no botão dela, mantido apertado) apaga.';

  @override
  String barPenSize(String size) {
    return 'Espessura $size';
  }

  @override
  String get barPenSizeExact => 'Tamanho exato…';

  @override
  String get barPlanner => 'Agenda';

  @override
  String get barPlannerEmpty => 'Agenda — todas as suas datas num lugar só';

  @override
  String barPlannerOverdue(int count) {
    return 'Agenda — $count para hoje ou atrasados';
  }

  @override
  String barPlannerToday(int count) {
    return 'Agenda — $count para hoje';
  }

  @override
  String get barQuestionCard => 'Cartão de pergunta';

  @override
  String get barQuote => 'Citação';

  @override
  String get barRedo => 'Refazer  (Ctrl+Y)';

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
    return 'Não deu para salvar: $reason';
  }

  @override
  String get barSettings => 'Configurações';

  @override
  String get barSettingsTip => 'Configurações…';

  @override
  String get barStrikethrough => 'Tachado';

  @override
  String get barStudy => 'Estudo';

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
      'Estudo — marque uma linha como Pergunta ou Definição para virar cartão';

  @override
  String barStudyExamCountdown(String when) {
    return ' · prova $when';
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
  String get barTagLine => 'Marcar esta linha (A fazer, Importante, Pergunta…)';

  @override
  String barTagged(String tags) {
    return 'Marcada: $tags';
  }

  @override
  String get barTextColour => 'Aplicar cor ao texto';

  @override
  String get barTextFont => 'Fonte do texto…';

  @override
  String get barTextSize => 'Tamanho do texto (pontos)';

  @override
  String get barTextSizeDisabled =>
      'Clique numa caixa de texto para mudar o tamanho';

  @override
  String get barToolEraser => 'Borracha  (E)';

  @override
  String get barToolHighlighter => 'Marca-texto  (H)';

  @override
  String get barToolLasso => 'Selecionar o traço com o laço';

  @override
  String get barToolPen => 'Caneta  (P)';

  @override
  String get barToolSelect => 'Selecionar / mover  (V)';

  @override
  String get barToolText => 'Texto  (T)';

  @override
  String get barUnderline => 'Sublinhado  (Ctrl+U)';

  @override
  String get barUndo => 'Desfazer  (Ctrl+Z)';

  @override
  String barUpdateTo(String version) {
    return 'Atualizar para $version…';
  }

  @override
  String get canvasDeleteSelection => 'Eliminar  (Del)';

  @override
  String get canvasGroupSelection => 'Agrupar  (Ctrl+G)';

  @override
  String get canvasUngroupSelection => 'Desagrupar  (Ctrl+Shift+G)';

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
  String get commonDelete => 'Apagar';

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
  String get commonOpenEllipsis => 'Abrir…';

  @override
  String get commonSkip => 'Pular';

  @override
  String importBringingIn(String name, int done, int total) {
    return 'A trazer «$name» — $done de $total páginas…';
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
      other: '$count páginas importadas, mas não foi possível trazer $detail.',
      one: '1 página importada, mas não foi possível trazer $detail.',
    );
    return '$_temp0';
  }

  @override
  String get importEmptyNotebook => 'Esse bloco de notas não tinha páginas.';

  @override
  String get importFailedGeneric =>
      'Não foi possível trazer esse bloco de notas.';

  @override
  String importFoundPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas para trazer. A começar…',
      one: '1 página para trazer. A começar…',
    );
    return '$_temp0';
  }

  @override
  String importFoundSections(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count secções encontradas — a ver o que contêm…',
      one: '1 secção encontrada — a ver o que contém…',
    );
    return '$_temp0';
  }

  @override
  String get importLookingAround => 'A examinar o seu bloco de notas…';

  @override
  String importPartialBroke(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Algo correu mal a meio, mas as $count páginas já trazidas estão aqui. O Openote termina o resto sozinho mais tarde.',
    );
    return '$_temp0';
  }

  @override
  String importPartialThrottled(String detail, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$detail As $count páginas já trazidas estão aqui. O Openote termina o resto sozinho mais tarde, ou pode começar de novo quando quiser.',
    );
    return '$_temp0';
  }

  @override
  String get importReading => 'A ler o bloco de notas…';

  @override
  String get importSigningIn => 'A iniciar sessão no OneNote…';

  @override
  String importStoppedKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Parado — as $count páginas já trazidas ficam. Pode terminar quando quiser.',
      one: 'Parado — a página já trazida fica. Pode terminar quando quiser.',
    );
    return '$_temp0';
  }

  @override
  String get importStopping => 'A parar…';

  @override
  String importThrottled(int seconds) {
    return 'A Microsoft pediu ao Openote para abrandar — continua em ${seconds}s. Nada do que já chegou se perde.';
  }

  @override
  String get importThrottledSoon =>
      'A Microsoft pediu ao Openote para abrandar — continua num momento. Nada do que já chegou se perde.';

  @override
  String importWritingPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'A importar $count páginas…',
      one: 'A importar 1 página…',
    );
    return '$_temp0';
  }

  @override
  String importWritingSection(String name) {
    return 'A importar «$name»…';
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
  String get insertEquationTip => 'Alt+=';

  @override
  String get insertFile => 'Arquivo';

  @override
  String get insertFlashcardItem => 'Cartão';

  @override
  String get insertGroupBringIn => 'Trazer';

  @override
  String get insertGroupLinkUp => 'Ligar';

  @override
  String get insertGroupWrite => 'Escrever';

  @override
  String get insertLinkToPage => 'Ligar a uma página';

  @override
  String get insertPageLink => 'Link';

  @override
  String get insertPageWindow => 'Janela';

  @override
  String get insertPdfAsCard => 'Como cartão — abre numa janela';

  @override
  String insertPdfFailed(String reason) {
    return 'A importação do PDF falhou: $reason';
  }

  @override
  String insertPdfImported(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count slides importados',
      one: '1 slide importado',
    );
    return '$_temp0$where — pegue a caneta e escreva por cima. O texto dos slides pode ser procurado.';
  }

  @override
  String get insertPdfOntoThisPage => ' nesta página';

  @override
  String get insertPdfPerSlide => 'Uma página por slide';

  @override
  String get insertPdfPrintout => 'Impresso nesta página';

  @override
  String get insertPdfSlides => 'Slides PDF';

  @override
  String get insertPdfUnreadable => 'Não deu para ler esse PDF.';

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
  String get insertTextBox => 'Caixa';

  @override
  String get insertVideo => 'Vídeo';

  @override
  String get insertVideoTip => 'Uma gravação de aula, ou qualquer link da web';

  @override
  String get linkEdit => 'Editar link…';

  @override
  String mathSemanticLabel(String latex) {
    return 'Equação: $latex';
  }

  @override
  String navAllCount(int total) {
    return 'Todos os $total';
  }

  @override
  String get navBinEmpty => 'Nada apagado.';

  @override
  String get navBinItems => 'Itens';

  @override
  String get navBinNotebooks => 'Cadernos';

  @override
  String navBinRetention(int days) {
    return 'O que está aqui é apagado de vez depois de $days dias.';
  }

  @override
  String get navClose => 'Fechar';

  @override
  String get navCollapse => 'Fechar o navegador  (Ctrl+\\)';

  @override
  String get navColour => 'Cor';

  @override
  String get navColourDefault => 'Padrão';

  @override
  String get navComingUp => 'EM BREVE';

  @override
  String get navDeleteForever => 'Apagar para sempre';

  @override
  String navDeleteForeverBody(String title, String caveat) {
    return '“$title” e todas as suas páginas serão removidas para sempre. Não dá para desfazer.$caveat';
  }

  @override
  String get navDeleteForeverTitle => 'Apagar de vez?';

  @override
  String get navDeletePermanently => 'Apagar de vez';

  @override
  String navDeletedGroup(String title) {
    return 'Grupo “$title” movido para a lixeira';
  }

  @override
  String navDeletedPage(String title) {
    return 'Página “$title” movida para a lixeira';
  }

  @override
  String navDeletedSection(String title) {
    return 'Seção “$title” movida para a lixeira';
  }

  @override
  String navDeletesInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Apaga em $days dias',
      one: 'Apaga em 1 dia',
    );
    return '$_temp0';
  }

  @override
  String get navDeletesSoon => 'Apaga em breve';

  @override
  String navExamCountdown(String when, String countdown) {
    return 'Prova $when · $countdown…';
  }

  @override
  String get navExpand => 'Abrir o navegador  (Ctrl+\\)';

  @override
  String get navSectionsHeader => 'Seções';

  @override
  String get navNewSectionOrGroup => 'Nova seção ou grupo';

  @override
  String get dropMoveAbove => 'Mover para cima';

  @override
  String get dropMoveBelow => 'Mover para baixo';

  @override
  String get dropMakeSubpage => 'Tornar subpágina';

  @override
  String get dropGroupTogether => 'Agrupar';

  @override
  String get dropMoveIntoGroup => 'Mover para o grupo';

  @override
  String get dropMoveToSection => 'Mover para esta seção';

  @override
  String get navBinEmptyAction => 'Esvaziar';

  @override
  String get navBinEmptyTitle => 'Esvaziar a lixeira?';

  @override
  String get navBinEmptyBody =>
      'Tudo o que está nela será removido de vez. Não é possível desfazer.';

  @override
  String get navBinEmptySharedNote =>
      'Os cadernos de uma pasta compartilhada são removidos apenas deste dispositivo.';

  @override
  String navBinDeleteOneBody(String title) {
    return '“$title” será removido de vez. Não é possível desfazer.';
  }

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
  String get navBinWhenToday => 'hoje';

  @override
  String get navBinWhenYesterday => 'ontem';

  @override
  String navBinWhenDaysAgo(int days) {
    return 'há $days dias';
  }

  @override
  String get reviewTitle => 'Revisar a escrita';

  @override
  String reviewChip(int count) {
    return '$count para revisar';
  }

  @override
  String get reviewChipClear => 'Nenhum problema de escrita';

  @override
  String get reviewTooltip => 'Revisar a escrita (F7)';

  @override
  String get reviewChecking => 'Verificando a escrita…';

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
  String get reviewAllClear => 'Não há nada para revisar nesta página.';

  @override
  String reviewFixedSpelling(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erros de ortografia corrigidos',
      one: '1 erro de ortografia corrigido',
    );
    return '$_temp0';
  }

  @override
  String reviewFixedGrammar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erros gramaticais corrigidos',
      one: '1 erro gramatical corrigido',
    );
    return '$_temp0';
  }

  @override
  String reviewFixedPunctuation(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erros de pontuação corrigidos',
      one: '1 erro de pontuação corrigido',
    );
    return '$_temp0';
  }

  @override
  String get navHideSections => 'Ocultar a lista de seções';

  @override
  String get navRecent => 'Recentes';

  @override
  String get navHomeEmpty =>
      'Ainda não há nada aqui.\n\nClique com o botão direito numa página e escolha Favorita para fixá-la; as páginas que você abre aparecem em Recentes.';

  @override
  String get navRecentTip => 'Páginas recentes e favoritas';

  @override
  String get navInPageContent => 'No conteúdo das páginas';

  @override
  String get navLinkCopied => 'Link copiado — cole em qualquer página';

  @override
  String navLockedCannotDelete(String title) {
    return '“$title” está bloqueada. Tire a senha antes de apagá-la.';
  }

  @override
  String navLockedNotEncrypted(String title) {
    return '“$title” está bloqueada. Ela fica escondida dentro do Openote, não criptografada no arquivo.';
  }

  @override
  String get navMenuAddFavourite => 'Adicionar aos favoritos';

  @override
  String get navMenuCopyLink => 'Copiar o link da página';

  @override
  String get navMenuDelete => 'Apagar';

  @override
  String get navMenuDuplicate => 'Duplicar';

  @override
  String get navMenuExportSectionPdf => 'Exportar a seção em PDF…';

  @override
  String get navMenuLock => 'Bloquear com uma senha…';

  @override
  String get navMenuMakeSubpage => 'Tornar subpágina';

  @override
  String get navMenuMoveBackOut => 'Tirar de subpágina';

  @override
  String get navMenuMoveDown => 'Mover para baixo';

  @override
  String get navMenuMoveToGroup => 'Mover para um grupo…';

  @override
  String get navMenuMoveUp => 'Mover para cima';

  @override
  String get navMenuNewPage => 'Nova página';

  @override
  String get navMenuPrint => 'Imprimir…';

  @override
  String get navMenuPrintSection => 'Imprimir a seção…';

  @override
  String get navMenuRecentChanges => 'Alterações recentes…';

  @override
  String get navMenuRemoveExam => 'Tirar a data da prova';

  @override
  String get navMenuRemoveFavourite => 'Tirar dos favoritos';

  @override
  String get navMenuRemovePasscode => 'Tirar a senha…';

  @override
  String get navMenuRename => 'Renomear';

  @override
  String get navMenuSetExam => 'Definir a data da prova…';

  @override
  String get navMenuSharePdf => 'Compartilhar em PDF…';

  @override
  String get navMenuSortAZ => 'Ordenar as páginas de A a Z';

  @override
  String get navMenuSortEdited => 'Ordenar pela última edição';

  @override
  String get navMoveSectionTo => 'Mover a seção para…';

  @override
  String navNewPageIn(String section) {
    return 'Nova página em $section';
  }

  @override
  String get navNewSection => 'Nova seção';

  @override
  String get navNewSectionGroup => 'Novo grupo';

  @override
  String get navNoGroupTopLevel => '(Sem grupo — nível principal)';

  @override
  String navNoMatches(String query) {
    return 'Nada encontrado para “$query”';
  }

  @override
  String get navNoPages => 'Ainda não há páginas';

  @override
  String get navNoSections => 'Ainda não há seções.\nCrie uma para começar.';

  @override
  String get navNotebooksTip =>
      'Cadernos — trocar, renomear, duplicar, importar';

  @override
  String get navOpen => 'Abrir';

  @override
  String navPasscodeRemoved(String title) {
    return 'Senha removida de “$title”.';
  }

  @override
  String get navRecycleBin => 'Lixeira';

  @override
  String get navRestore => 'Restaurar';

  @override
  String get navSave => 'Salvar';

  @override
  String navSavedTo(String path) {
    return 'Salvo em $path';
  }

  @override
  String get navSearchHint => 'Procurar ou ir para…';

  @override
  String get navSection => 'Seção';

  @override
  String get navShowSections => 'Mostrar a lista de seções';

  @override
  String get navUndo => 'Desfazer';

  @override
  String get navUntitled => 'Sem título';

  @override
  String nbCheckingPageProgress(int done, int total) {
    return 'Conferindo a página $done de $total…';
  }

  @override
  String get nbCheckingPages => 'Conferindo as páginas…';

  @override
  String get nbConfirmBin =>
      'Mover para a lixeira? Dá para restaurar por aqui.';

  @override
  String get nbConfirmBinShared =>
      'Este caderno está numa pasta partilhada. Removê-lo deste dispositivo deixa-o na pasta e nos teus outros dispositivos — podes voltar a adicioná-lo quando quiseres com Abrir.';

  @override
  String get nbRemoveFromComputer => 'Remover deste dispositivo';

  @override
  String get nbDeleteEverywhere => 'Apagar em todo o lado…';

  @override
  String nbDeleteEverywhereTitle(String title) {
    return 'Apagar “$title” em todo o lado?';
  }

  @override
  String get nbDeleteEverywhereBody =>
      'Isto apaga-o da pasta partilhada, por isso desaparece de todos os dispositivos que a usam. Não dá para desfazer.';

  @override
  String get nbDeleteEverywhereConfirm => 'Apagar em todo o lado';

  @override
  String nbRemoveSharedTitle(String title) {
    return 'Remover “$title” deste dispositivo?';
  }

  @override
  String get nbRemoveSharedBody =>
      'Fica na pasta partilhada e nos teus outros dispositivos. Podes voltar a adicioná-lo quando quiseres com Abrir.';

  @override
  String get nbCoreMissing =>
      'A importação do OneNote precisa do núcleo Rust — compile onote_core.dll (veja rust/onote_core/INTEGRATION.md).';

  @override
  String get nbCreate => 'Criar';

  @override
  String get nbDuplicate => 'Duplicar';

  @override
  String nbDuplicateGroup(int copies, String title, int pages, String size) {
    return '$copies cópias de “$title” · $pages páginas cada · $size voltariam';
  }

  @override
  String get nbDuplicates =>
      'Possíveis duplicados · mesmo título e mesmo número de páginas';

  @override
  String get nbDuplicatesHint =>
      'Fique com o maior — o menor costuma ser uma importação interrompida no meio. As cópias apagadas vão para a lixeira.';

  @override
  String get nbGetStarted => 'Começar';

  @override
  String get nbImport => 'Importar';

  @override
  String get nbImportBusy =>
      'Já há uma importação em andamento — uma de cada vez.';

  @override
  String get nbImportGit => 'De um endereço git';

  @override
  String get nbImportDriveFolder => 'Abrir de uma pasta do Drive';

  @override
  String get nbImportInto => 'Importar para um caderno novo';

  @override
  String get nbImportMarkdown => 'Pasta de Markdown';

  @override
  String get nbImportOne => 'Seção do OneNote (.one)';

  @override
  String get nbImportOnepkg => 'Caderno do OneNote (.onepkg)';

  @override
  String get nbImportStarted =>
      'Importando em segundo plano — pode continuar; o cartão no canto avisa quando terminar.';

  @override
  String nbImportedFromOneNote(String what, String strokeNote) {
    return 'Importado $what do OneNote.$strokeNote';
  }

  @override
  String nbImportedNamed(String name) {
    return '$name importado';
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
  String nbImportedProgress(String done) {
    return 'Importado $done';
  }

  @override
  String nbInBin(int days) {
    return 'Na lixeira · apagado depois de $days dias';
  }

  @override
  String get nbMoveToBin => 'Mover para a lixeira';

  @override
  String get nbNameHint => 'Nome do caderno';

  @override
  String get nbNeedsNativeCore =>
      'A importação do OneNote precisa do núcleo Rust — compile onote_core.dll e coloque ao lado do aplicativo.';

  @override
  String get nbNew => 'Novo';

  @override
  String get nbNewTitle => 'Caderno novo';

  @override
  String get nbNoMarkdown => 'Nenhum arquivo Markdown encontrado nessa pasta.';

  @override
  String get nbNothingToRepair =>
      'Nada a reparar — todas as páginas estão em dia.';

  @override
  String get nbOneFileEmpty => 'Não deu para ler nada desse arquivo .one.';

  @override
  String get nbOnePkgFileType => 'Pacote de caderno do OneNote';

  @override
  String nbOpenCount(int count) {
    return '$count abertos';
  }

  @override
  String get nbOpenThis => 'Abrir este caderno';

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
  String get nbRepair => 'Reparar';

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
  String objectRowBackground(String kind) {
    return 'Fundo: $kind';
  }

  @override
  String get objectRowBackgroundBlank => 'em branco';

  @override
  String get objectRowBackgroundDotted => 'pontilhado';

  @override
  String get objectRowBackgroundGrid => 'quadriculado';

  @override
  String get objectRowBackgroundRuled => 'pautado';

  @override
  String get objectRowCanvasMode =>
      'Modo tela livre: sem limites — clique para páginas';

  @override
  String get objectRowCharacters => 'Caracteres';

  @override
  String get objectRowCharactersNoSpaces => 'Sem espaços';

  @override
  String get objectRowLandscape => 'Paisagem';

  @override
  String get objectRowLandscapeSuffix => ' paisagem';

  @override
  String objectRowMinutes(int n) {
    return '$n min';
  }

  @override
  String objectRowPageMode(String paper, String landscape) {
    return 'Modo página: $paper$landscape — clique para tela livre';
  }

  @override
  String get objectRowPaperSize => 'Tamanho do papel';

  @override
  String get objectRowReadingTime => 'Tempo de leitura';

  @override
  String get objectRowSnapOff => 'Alinhar à grade: NÃO — posição livre';

  @override
  String get objectRowSnapOn =>
      'Alinhar à grade: SIM (a grade aparece ao arrastar)';

  @override
  String get objectRowWordCount =>
      'Palavras nesta página — clique para ver caracteres e tempo de leitura';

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
  String get objectRowZoomFit => 'Ajustar o zoom ao conteúdo';

  @override
  String get objectRowZoomIn => 'Aproximar  (Ctrl+=)';

  @override
  String get objectRowZoomOut => 'Afastar  (Ctrl+-)';

  @override
  String objectRowZoomPercent(int percent) {
    return '$percent%';
  }

  @override
  String get objectRowZoomReset =>
      'Voltar a 100% e ao topo da página  (Ctrl+0)';

  @override
  String get onboardingCloudAction => 'Iniciar sessão';

  @override
  String get onboardingCloudBody =>
      'Inicie sessão na Microsoft e escolha um bloco de notas. Não é preciso exportar nada antes, e funciona em qualquer dispositivo.';

  @override
  String get onboardingCloudTitle => 'Trazer notas do OneNote';

  @override
  String get onboardingExportMacNote =>
      'No Mac, ou só com a versão da Store: exporte uma seção por vez como .one, ou peça a um PC com Windows para gerar o .onepkg. O Openote nunca entra na sua conta da Microsoft — ele só lê o arquivo que você entrega.';

  @override
  String get onboardingExportSteps =>
      '1. Abra o OneNote para Windows (o aplicativo de dispositivo — as versões da Store e da web não exportam).\n2. Deixe o caderno terminar de sincronizar, para estar tudo neste dispositivo.\n3. Arquivo ▸ Exportar ▸ Bloco de Anotações ▸ Pacote do OneNote (*.onepkg), e então Exportar.\n4. Volte aqui e escolha esse arquivo.';

  @override
  String get onboardingExportTitle => 'Exportar do OneNote';

  @override
  String get onboardingFreshAction => 'Começar do zero';

  @override
  String get onboardingFreshBody =>
      'Um bloco de notas vazio, pronto a escrever. Pode trazer as suas notas mais tarde.';

  @override
  String get onboardingFreshTitle => 'Começar um bloco de notas novo';

  @override
  String get onboardingImportDone => 'Seu caderno está pronto';

  @override
  String get onboardingImportRunning =>
      'Pode continuar — isto roda em segundo plano, e o cartão no canto avisa quando terminar.';

  @override
  String onboardingImportingFile(String fileName) {
    return 'Importando $fileName';
  }

  @override
  String get onboardingNoNativeCore =>
      'A importação do OneNote precisa do núcleo nativo, que esta versão não inclui.';

  @override
  String get onboardingOneNoteAction => 'Escolher arquivo…';

  @override
  String get onboardingOneNoteBody =>
      'Páginas, formatação, imagens, traços e marcadores de um .onepkg. Roda em segundo plano — pode continuar enquanto isso.';

  @override
  String get onboardingOneNoteHideSteps => 'Esconder os passos';

  @override
  String get onboardingOneNoteHowTo => 'Como eu exporto?';

  @override
  String get onboardingOneNoteTitle => 'Trazer anotações do OneNote';

  @override
  String get onboardingOnePkgFileType => 'Pacote de caderno do OneNote';

  @override
  String get onboardingOpenFailed =>
      'O Openote não conseguiu abrir esse caderno.';

  @override
  String onboardingReadFailed(String reason) {
    return 'Não deu para ler esse arquivo: $reason';
  }

  @override
  String get onboardingStartWriting => 'Começar a escrever';

  @override
  String get onboardingStep1Body =>
      'Clique em qualquer lugar e comece a escrever — a caixa aparece onde você clicou, e só quando você digita. Mova pela barra de cima, e arraste imagens de onde quiser.';

  @override
  String get onboardingStep1Title => 'A página é uma tela';

  @override
  String get onboardingStep2Body =>
      'Digite 1/2 ou aperte Alt+= e a notação de verdade vai se formando enquanto você escreve, numa caixa própria ou no meio da frase. A aba Desenhar aceita caneta, dedo ou mouse.';

  @override
  String get onboardingStep2Title =>
      'Matemática e desenho, junto com as palavras';

  @override
  String get onboardingStep3Body =>
      'Um arquivo aberto e legível por caderno — sem conta, sem amarras. Coloque numa pasta que sua nuvem já sincroniza e todos os aparelhos ficam juntos.';

  @override
  String get onboardingStep3Title => 'Suas anotações são um arquivo seu';

  @override
  String get onboardingSyncAction => 'Configurar…';

  @override
  String get onboardingSyncBodyAlso =>
      'Nenhum desses? Escolha você mesmo a pasta.';

  @override
  String get onboardingSyncBodyFirst =>
      'Drive, OneDrive, iCloud, Dropbox, Syncthing, um NAS — ou um repositório do GitHub.';

  @override
  String get onboardingSyncTitle => 'Sincronizar com outro aparelho';

  @override
  String get oneNoteCloudContinue => 'Continuar com a Microsoft';

  @override
  String get oneNoteCloudEmpty =>
      'Não foram encontrados blocos de notas nesta conta.';

  @override
  String get oneNoteCloudIntro =>
      'O Openote vai ler os seus blocos de notas do OneNote. Não os pode alterar.';

  @override
  String get oneNoteCloudLoading => 'A procurar os seus blocos de notas…';

  @override
  String get oneNoteCloudNoInk =>
      'As tabelas são ajustadas à página em vez de manterem a largura exacta, e a cor e o tipo de letra do texto não são mantidos.';

  @override
  String get oneNoteCloudOther => 'Usar outra conta';

  @override
  String get oneNoteCloudSignIn => 'Iniciar sessão na Microsoft';

  @override
  String get oneNoteCloudSigningIn => 'A aguardar o seu navegador…';

  @override
  String get oneNoteCloudTitle => 'Trazer um bloco de notas do OneNote';

  @override
  String get oneNoteFileBody =>
      'Sem iniciar sessão, e a cópia mais fiel: as tabelas mantêm a largura exacta. Vai precisar do OneNote no Windows para exportar o bloco de notas primeiro.';

  @override
  String get oneNoteFileTitle => 'Usar um ficheiro exportado';

  @override
  String get oneNotePickTitle => 'Qual bloco de notas?';

  @override
  String get oneNoteSignInBody =>
      'Escolha um bloco de notas e vem directamente, sem exportar nada antes. Funciona em qualquer dispositivo.';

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
      'Não — conecte o Claude ou outros assistentes de IA.';

  @override
  String get settingsAiOn =>
      'Sim — a IA deste dispositivo pode ler suas anotações.';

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
    return 'A mostrar a $size: esta janela é demasiado pequena para mais.';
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
      'Mantenha pressionado para usar essa ferramenta.';

  @override
  String get settingsPenTest => 'Teste de caneta e toque';

  @override
  String get settingsPenTestHint => 'O que a caneta e seus botões informam.';

  @override
  String get settingsShortcuts => 'Atalhos de teclado';

  @override
  String get settingsShortcutsHint => 'Ctrl+/';

  @override
  String get settingsReportProblem =>
      'Comunicar um problema ou sugerir uma ideia';

  @override
  String get settingsReportProblemHint =>
      'Abre o GitHub. É preciso uma conta gratuita do GitHub.';

  @override
  String get settingsSpellCheck => 'Corretor ortográfico';

  @override
  String get settingsTheme => 'Tema';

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
      'Alterna entre um visual claro e um escuro quando o dispositivo o faz.';

  @override
  String get settingsWhenLight => 'Quando o meu dispositivo é claro';

  @override
  String get settingsWhenDark => 'Quando o meu dispositivo é escuro';

  @override
  String get settingsThemeGallery => 'Visuais';

  @override
  String settingsThemeFollowingLight(String name) {
    return 'O seu dispositivo está no modo claro agora, por isso o Openote mostra $name.';
  }

  @override
  String settingsThemeFollowingDark(String name) {
    return 'O seu dispositivo está no modo escuro agora, por isso o Openote mostra $name.';
  }

  @override
  String get settingsFestive => 'Decorações sazonais';

  @override
  String get settingsThemeDark => 'Escuro';

  @override
  String get settingsThemeLight => 'Claro';

  @override
  String get settingsThemeSystem => 'Sistema';

  @override
  String get settingsTitle => 'Configurações';

  @override
  String get settingsTouchDrawing => 'Desenhar com o dedo';

  @override
  String get settingsTouchDrawingHint => 'Dois dedos sempre movem e ampliam.';

  @override
  String settingsUpToDate(String version) {
    return 'Está tudo em dia ($version é a versão mais recente).';
  }

  @override
  String settingsVersion(String version) {
    return 'Openote $version';
  }

  @override
  String get settingsWelcomeTour => 'Tour de boas-vindas';

  @override
  String get settingsWelcomeTourHint =>
      'Três minutos sobre como funciona a tela.';

  @override
  String get settingsWhatsNew => 'Novidades';

  @override
  String get settingsWriting => 'Escrita e desenho';

  @override
  String get shellAlreadyUpToDate => 'Já está em dia.';

  @override
  String get shellCheatSheet =>
      'V selecionar · T texto · P caneta · H marcar · E apagar · Ctrl+Z desfazer · Ctrl+roda zoom';

  @override
  String get shellCloseEsc => 'Fechar (Esc)';

  @override
  String get shellCreateFirstPage => 'Crie sua primeira página';

  @override
  String get shellDemoNothingSaved => 'Demonstração — nada é guardado';

  @override
  String get shellEmptyBody =>
      'Tudo o que você faz aqui fica no seu aparelho,\nnum formato aberto que é seu.';

  @override
  String get shellEmptyTitle => 'Uma página aberta espera por você';

  @override
  String get shellFindOnThisPage => 'Procurar nesta página…';

  @override
  String get shellHeadingsHint =>
      'Comece uma linha com # para fazer um título — a estrutura se monta sozinha enquanto você escreve.';

  @override
  String get shellLinkedFrom => 'Ligada a partir de';

  @override
  String get shellLinksTo => 'Aponta para';

  @override
  String get shellNextMatch => 'Próximo resultado (Enter)';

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
  String get shellNothingReplaced => 'Nada foi substituído';

  @override
  String shellPageLocked(String title) {
    return '“$title” está bloqueada';
  }

  @override
  String get shellPreviousMatch => 'Resultado anterior (Shift+Enter)';

  @override
  String shellPulled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count alterações recebidas',
      one: '1 alteração recebida',
    );
    return '$_temp0';
  }

  @override
  String get shellReplace => 'Substituir';

  @override
  String get shellReplaceAll => 'Todas';

  @override
  String get shellReplaceWith => 'Substituir por…';

  @override
  String shellReplaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ocorrências substituídas',
      one: '1 ocorrência substituída',
    );
    return '$_temp0';
  }

  @override
  String shellRustLinked(String build) {
    return 'O núcleo Rust (onote-core) está ligado e calcula o hash do conteúdo desta página ao salvar.\n$build';
  }

  @override
  String get shellRustMissing =>
      'Rodando com o motor em Dart puro. Compile a biblioteca onote-core para ligar o núcleo Rust.';

  @override
  String get shellSavedLocally =>
      'Esta página está salva no seu arquivo .onote local.';

  @override
  String get shellSavedOnDevice => 'Salvo neste dispositivo';

  @override
  String get shellSaving => 'Salvando…';

  @override
  String shellTagGroup(String tag, int count) {
    return '$tag  ($count)';
  }

  @override
  String get shellTagTheLine => 'Marcar a linha em que você está';

  @override
  String get shellTagsHint =>
      'Os marcadores assinalam uma linha — a fazer, importante, pergunta, definição — para você achar de novo, revisar ou dar um prazo.';

  @override
  String get shellUnlock => 'Desbloquear';

  @override
  String get tableColumnLeft => 'Inserir coluna à esquerda';

  @override
  String get tableColumnRight => 'Inserir coluna à direita';

  @override
  String get tableDeleteColumn => 'Eliminar coluna';

  @override
  String get tableDeleteRow => 'Eliminar linha';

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
  String get touchDrawAuto => 'Auto (a caneta manda)';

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
  String get updateSavedClosing =>
      'Suas notas estão salvas. O Openote vai fechar, atualizar-se e abrir novamente.';

  @override
  String get updateWillRestart =>
      'Suas notas serão salvas primeiro. O Openote fecha enquanto a atualização é instalada e depois abre sozinho.';

  @override
  String get updateInstallYourself =>
      'Você vai precisar baixar e instalar você mesmo.';

  @override
  String get updateNotNow => 'Agora não';

  @override
  String get updateNow => 'Atualizar agora';

  @override
  String get updateDownload => 'Baixar';

  @override
  String get settingsGrammarCheck => 'Verificar a gramática';

  @override
  String get settingsAutoCorrect =>
      'Corrigir pequenos erros de digitação ao escrever';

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
      'Por enquanto, gramática, correção de erros de digitação e maiúsculas só funcionam em inglês. Em outros idiomas ficam desativadas.';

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
  String get navOpening => 'Abrindo este caderno…';

  @override
  String get openFolderTitle => 'Abrir um caderno de uma pasta';

  @override
  String get openFolderBody =>
      'Escolha a pasta onde seus cadernos ficam, como uma do Google Drive, OneDrive ou Dropbox. O Openote procura cadernos dentro dela.';

  @override
  String get openFolderChoose => 'Escolher uma pasta…';

  @override
  String get openFolderNone =>
      'Nenhum caderno foi encontrado ali. Escolha a pasta que contém seus cadernos, ou a pasta do próprio caderno (o nome termina em .onotebook).';

  @override
  String get openFolderLooking => 'Procurando cadernos…';

  @override
  String get openFolderAndroidHint =>
      'Escolha a pasta onde estão seus cadernos. No Google Drive costuma ser a chamada “Openote”. Depois toque em “Usar esta pasta”.';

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
  String get protectBetaHeadline =>
      'Beta: isto esconde a página no Openote, mas ainda não a criptografa.';

  @override
  String get protectBetaBody =>
      'Por enquanto, qualquer pessoa com o arquivo do seu bloco de notas ainda consegue ler a página, e uma senha esquecida não pode ser recuperada. Uma criptografia de verdade está planejada.';

  @override
  String get protectPasscode => 'Senha';

  @override
  String get protectPasscodeAgain => 'Repita a senha';

  @override
  String get protectAskAgain => 'Pedir de novo…';

  @override
  String get protectLock => 'Bloquear';

  @override
  String get protectEnterPasscode => 'Digite uma senha.';

  @override
  String get protectMismatch => 'As duas senhas não coincidem.';

  @override
  String get protectWrong => 'Essa não é a senha.';

  @override
  String get protectPolicyAlways => 'Sempre que for aberta';

  @override
  String get protectPolicyTenMinutes => 'Por 10 minutos';

  @override
  String get protectPolicyOneHour => 'Por 1 hora';

  @override
  String get protectPolicySession => 'Até o Openote ser fechado';

  @override
  String get linkTitleNew => 'Link';

  @override
  String get linkTitleEdit => 'Editar link';

  @override
  String get linkTextToShow => 'Texto exibido';

  @override
  String get linkNothingSelected =>
      'Não havia nada selecionado para virar link';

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
      'Isso não parece um endereço que o Openote consiga abrir. Tente algo como https://example.com';

  @override
  String get linkNoCaret => 'Coloque primeiro o cursor onde o link deve ficar.';

  @override
  String get linkOneLine =>
      'Um link precisa ficar em uma única linha. Selecione palavras de uma só linha.';

  @override
  String get linkOnObject =>
      'Uma imagem, uma tabela ou um cartão não pode ter link. Coloque-o em algumas palavras.';

  @override
  String get linkOnMaths =>
      'Uma equação não pode ter link — os colchetes fazem parte da matemática.';

  @override
  String get linkBrackets =>
      'O texto de um link não pode ter colchetes. Selecione algo sem eles.';

  @override
  String get linkNested =>
      'Esse texto já tem formatação ou link. Selecione palavras simples, ou clique dentro do link para editá-lo.';

  @override
  String get alertsTitle => 'Alertas antes das aulas';

  @override
  String get alertsIntro =>
      'O Openote pode avisar antes de começar algo do seu horário. Ele deduz o tipo de cada evento pelo nome, então escolha os tipos pelos quais você quer mesmo ser interrompido.';

  @override
  String get alertsPreset => 'Avisar 10 minutos antes das aulas';

  @override
  String get alertsAllOff => 'Desativar todos';

  @override
  String get alertsWhileRunning =>
      'Os alertas aparecem dentro do Openote, então só chegam a você enquanto ele está aberto. O que você perder fica esperando neste painel na próxima vez que abrir.';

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
  String get eventKindOther => 'Todo o resto';

  @override
  String get commonOk => 'OK';

  @override
  String get saveProblemNotAddedShort => 'Isso não foi adicionado';

  @override
  String get saveProblemNotAdded =>
      'O Openote não conseguiu salvar a imagem ou o arquivo que você acabou de adicionar, então ele não está no seu caderno.\n\nVerifique se o disco não está cheio e se a pasta do caderno não está como somente leitura, depois cole ou arraste de novo.';

  @override
  String get saveProblemNotOnDriveShort => 'Ainda não está no Drive';

  @override
  String get saveProblemNotOnDrive =>
      'Suas alterações estão salvas neste celular. Não foi possível enviá-las para a pasta do Drive agora (sem conexão, ou a pasta não está acessível); elas serão enviadas quando a pasta puder ser acessada.';

  @override
  String get saveProblemNotRecordedShort => 'Salvo, mas não registrado';

  @override
  String get saveProblemNotRecorded =>
      'O Openote salvou suas notas neste dispositivo, mas não conseguiu adicionar a alteração ao histórico deste caderno.\n\nO histórico é a cópia que seus outros dispositivos, seus backups e suas pastas compartilhadas leem, então eles podem ficar para trás até isso voltar a funcionar. Nada do que você escreveu foi perdido.\n\nVerifique se o disco não está cheio, se a pasta do caderno não está como somente leitura e se um app de nuvem como o OneDrive ou o Google Drive já terminou de usá-la. O Openote tenta de novo toda vez que você salva.';

  @override
  String get saveProblemPageShort => 'Não salvo: alterações na memória';

  @override
  String get saveProblemPage =>
      'O Openote não conseguiu salvar esta página no seu dispositivo.\n\nSuas alterações continuam na tela e o Openote vai tentar de novo na próxima vez que você digitar ou fechar a janela. Na primeira vez que você fechar a janela, ela continua aberta para você resolver isso; se fechar de novo, o Openote sai sem essas alterações.\n\nVerifique se o disco não está cheio e se o caderno não está aberto em outro programa.';

  @override
  String get saveProblemPicturesShort => 'Algumas imagens podem estar faltando';

  @override
  String saveProblemPictures(int count) {
    return 'O Openote guarda uma segunda cópia de cada imagem e desenho dentro da própria pasta deste caderno, para que seus outros dispositivos e seus backups também possam mostrá-los.\n\nPara $count deles, o Openote não encontrou dados íntegros em nenhum lugar deste dispositivo — nem nessa segunda cópia, nem no arquivo de trabalho do caderno. Até que apareçam (de outro dispositivo, de um backup ou adicionando a imagem de novo), eles vão aparecer em branco onde forem usados, neste dispositivo e em qualquer outro.\n\nVerifique se o disco não está cheio e se a pasta não está como somente leitura, depois feche o caderno e abra de novo. O Openote tenta de novo toda vez que você o abre.';
  }

  @override
  String get saveProblemListLockedShort =>
      'Sua lista de cadernos está bloqueada';

  @override
  String get saveProblemNewerShort => 'Só leitura: de um Openote mais novo';

  @override
  String get saveProblemNewer =>
      'Este caderno tem alterações feitas por uma versão mais nova do Openote, e esta versão não consegue lê-las.\n\nPor isso o Openote está mostrando este caderno sem alterá-lo. Tudo nele está seguro e nada do que você fizer aqui pode danificá-lo — mas o que você digitar agora não será mantido.\n\nAtualize o Openote para a versão mais recente para poder editá-lo de novo.';

  @override
  String get saveProblemListShort => 'A lista de cadernos não foi salva';

  @override
  String get saveProblemList =>
      'O Openote não conseguiu salvar sua lista de cadernos e as configurações. A janela vai continuar aberta na primeira vez que você fechá-la. Verifique o disco e tente de novo, ou feche a janela outra vez para sair mesmo assim.';

  @override
  String get mcpTitle => 'Acesso de IA';

  @override
  String get mcpIntro =>
      'Deixe um assistente de IA — como o Claude — ler suas notas, pesquisar nelas, fazer perguntas para você e criar flashcards a partir delas. Só funciona enquanto o Openote está aberto, só neste dispositivo, e tudo o que ele adiciona é uma edição normal: Ctrl+Z desfaz.';

  @override
  String get mcpPasscodeNote =>
      'Tudo o que tem senha continua privado: um assistente de IA não pode ver nem alterar, mesmo enquanto você está com ele desbloqueado. A senha bloqueia o Openote, não o arquivo em si, então uma ferramenta de IA que consegue abrir arquivos no seu dispositivo ainda poderia lê-lo.';

  @override
  String mcpCouldNotStart(String error) {
    return 'Não foi possível iniciar: $error';
  }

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
      'Um assistente de IA procura o Openote quando inicia. Se o seu já estava aberto, reinicie-o.';

  @override
  String mcpClientIsSetUp(String name) {
    return '$name — configurado';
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
      'O site do ChatGPT não pode ser conectado: os conectores dele rodam nos servidores da OpenAI, que não enxergam o seu dispositivo. O botão acima é para o app de desktop, que lê as configurações deste dispositivo. O app do Gemini é o mesmo caso do site — a CLI dele tem um botão.';

  @override
  String get mcpCopyAddress => 'Copiar endereço';

  @override
  String get mcpCopyConfiguration => 'Copiar configuração';

  @override
  String get mcpOtherTools => 'Outras ferramentas de IA (avançado)';

  @override
  String get mcpOtherToolsBody =>
      'O Openote fala MCP, o padrão que as ferramentas de IA usam para se conectar a apps. Qualquer ferramenta compatível com MCP pode usar isto — a chave contida é uma senha, então cole-a só em ferramentas em que você confia.';

  @override
  String mcpListening(String port) {
    return 'Escutando na porta $port, só neste dispositivo.';
  }

  @override
  String get mcpNotListening => 'Não está escutando.';

  @override
  String get mcpCopyConfig => 'Copiar config';

  @override
  String get mcpCliIntro =>
      'Ou, para ferramentas de linha de comando, execute uma vez:';

  @override
  String get mcpCopyCommand => 'Copiar comando';

  @override
  String get mcpCopied =>
      'Copiado. A chave contida é uma senha — cole-a só nas suas próprias ferramentas.';

  @override
  String get mcpChatGptUnreadable =>
      'Não foi possível ler o arquivo de configurações do ChatGPT, então o Openote não mexeu nele. Os dados de conexão em Avançado continuam funcionando.';

  @override
  String get mcpChatGptUnparsable =>
      'O arquivo de configurações do ChatGPT tem algo que o Openote não entende, então ele não foi alterado. Copie a configuração em Avançado e adicione-a manualmente.';

  @override
  String mcpSaveFailed(String error) {
    return 'Não foi possível salvar a conexão: $error';
  }

  @override
  String get mcpChatGptSetUp =>
      'Configurado. Reinicie o app de desktop do ChatGPT e o Openote vai aparecer entre os servidores MCP dele. O site não pode usar isto — só um app neste dispositivo consegue ver o Openote.';

  @override
  String get mcpChatGptSavedOnly =>
      'Salvo. O Openote vai aparecer assim que o app de desktop do ChatGPT ou a CLI do Codex estiverem instalados neste dispositivo.';

  @override
  String mcpClientUnreadable(String name) {
    return 'Não foi possível ler o arquivo de configurações de $name, então o Openote não mexeu nele. Os dados de conexão em Avançado continuam funcionando em qualquer ferramenta compatível com MCP.';
  }

  @override
  String mcpClientSetUp(String name) {
    return 'Configurado. Se $name já estiver aberto, reinicie-o — ele procura o Openote quando inicia. Depois pergunte sobre suas notas: experimente \"faça perguntas sobre o que escrevi esta semana\".';
  }

  @override
  String mcpClientNotInstalled(String name) {
    return 'O Openote está pronto, mas $name ainda não parece estar instalado neste dispositivo. Assim que estiver, a conexão vai funcionar sozinha.';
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
      other:
          '$count cartões exportados — importe no Anki com Arquivo ▸ Importar',
      one: '1 cartão exportado — importe no Anki com Arquivo ▸ Importar',
    );
    return '$_temp0';
  }

  @override
  String get studyForgetTitle => 'Esquecer o agendamento deste baralho?';

  @override
  String studyForgetBody(String scope) {
    String _temp0 = intl.Intl.selectLogic(
      scope,
      {
        'page':
            'Todos os cartões desta página voltam a ser novos. Suas notas não são alteradas.',
        'section':
            'Todos os cartões desta seção voltam a ser novos. Suas notas não são alteradas.',
        'other':
            'Todos os cartões do caderno inteiro voltam a ser novos. Suas notas não são alteradas.',
      },
    );
    return '$_temp0';
  }

  @override
  String get studyForget => 'Esquecer';

  @override
  String studyResetCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cartões redefinidos',
      one: '1 cartão redefinido',
    );
    return '$_temp0';
  }

  @override
  String get studyEnd => 'Encerrar';

  @override
  String get studyDeckActions => 'Ações do baralho';

  @override
  String get studyExportAnki => 'Exportar para o Anki…';

  @override
  String get studySetExam => 'Definir data da prova…';

  @override
  String get studyChangeExam => 'Alterar data da prova…';

  @override
  String get studyRemoveExam => 'Remover data da prova';

  @override
  String get studyForgetSchedule => 'Esquecer agendamento…';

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
  String studyReview(String count) {
    return 'Revisar $count';
  }

  @override
  String get studyAllCaughtUp => 'Tudo em dia.';

  @override
  String studyAllCaughtUpNext(String delay) {
    return 'Tudo em dia — próximo cartão em $delay.';
  }

  @override
  String studyPracticeAll(String count) {
    return 'Praticar todos os $count';
  }

  @override
  String get studyPracticeNote => 'Praticar não muda seu agendamento.';

  @override
  String get studyThisSection => 'Estudar esta seção';

  @override
  String studyExamWhen(String when) {
    return 'Prova $when';
  }

  @override
  String get studyKeepSchedule => 'Estes cartões mantêm o agendamento.';

  @override
  String get studyExamGoodLuck => 'Todos os cartões vistos. Boa sorte!';

  @override
  String studyExamUnseenToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count que você ainda não viu.',
    );
    return '$_temp0';
  }

  @override
  String studyAllSeen(String count) {
    return 'Todos os $count vistos — continue revisando.';
  }

  @override
  String studyToLearn(String count, String perDay) {
    return '$count para aprender · $perDay por dia dão conta até lá';
  }

  @override
  String get studyExamToday => 'Prova hoje';

  @override
  String get studySeen => 'VISTOS';

  @override
  String studyNOfM(String n, String total) {
    return '$n de $total';
  }

  @override
  String get studyAddExam => 'Adicionar data da prova';

  @override
  String studyReviewedToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count revisados hoje',
      one: '1 revisado hoje',
    );
    return '$_temp0';
  }

  @override
  String get studyNothingToday => 'Nada revisado hoje';

  @override
  String studyStreakAtRisk(String days) {
    return 'Sequência de $days dias — mantenha hoje';
  }

  @override
  String studyStreak(String days, String today) {
    return 'Sequência de $days dias · $today hoje';
  }

  @override
  String studyActivityTip(String days) {
    return 'Revisões dos últimos $days dias';
  }

  @override
  String get studyDeck => 'Baralho';

  @override
  String get studyNoCards => 'Ainda não há cartões aqui.';

  @override
  String get studyRecipeQuestion =>
      'Marque uma pergunta. A linha recuada abaixo dela é a resposta.';

  @override
  String get studyRecipeDefinition =>
      'Marque uma definição escrita como “termo — significado”.';

  @override
  String get studyRecipeCloze =>
      'Destaque parte de uma linha marcada para ocultá-la no lugar.';

  @override
  String get studyCardsAreNotes =>
      'Os cartões são uma visão das suas notas, então editar a nota edita o cartão — não há nada separado para manter.';

  @override
  String studyReviewedCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cartões revisados',
      one: '1 cartão revisado',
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
  String get studyExamTodayDot => 'Prova hoje.';

  @override
  String studyUntilExam(String countdown) {
    return '$countdown até a prova.';
  }

  @override
  String studyUntilExamUnseen(String countdown, String count) {
    return '$countdown até a prova · $count ainda não vistos.';
  }

  @override
  String studyReviewAgain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Revisar esses $count de novo',
      one: 'Revisar esse de novo',
    );
    return '$_temp0';
  }

  @override
  String studyKeepGoing(String count) {
    return 'Continuar — $count para revisar';
  }

  @override
  String get studyPracticeBadge => 'PRÁTICA';

  @override
  String get studyShowAnswer => 'Mostrar resposta';

  @override
  String get studyOpenNote => 'Abrir a nota';

  @override
  String get studyAnswerHidden => 'Resposta oculta';

  @override
  String get studyAnswer => 'RESPOSTA';

  @override
  String get cardQuestion => 'PERGUNTA';

  @override
  String get cardAnswer => 'RESPOSTA';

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
  String get studyFillBlank => 'PREENCHA A LACUNA';

  @override
  String studyExamMenu(String when, String countdown) {
    return 'Prova $when · $countdown…';
  }

  @override
  String get examDateTitle => 'Data da prova';

  @override
  String examTitleFor(String section) {
    return 'Prova — $section';
  }

  @override
  String examRemoved(String date) {
    return 'Data da prova removida ($date). Seus cartões não mudaram.';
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
  String get examNoTime => 'Sem horário definido';

  @override
  String get examTimeOptional =>
      'A contagem regressiva e o plano de revisão funcionam em dias inteiros, então o horário é opcional.';

  @override
  String get examShownOnDay =>
      'Mostrado no dia. A contagem regressiva continua em dias inteiros.';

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
  String get planShowList => 'Mostrar a lista';

  @override
  String get planShowMonth => 'Mostrar o mês';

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
  String get planDoneAll => 'Concluir todos';

  @override
  String planTimetableError(String error) {
    return 'Horário: $error. Mostrando a última cópia.';
  }

  @override
  String planCalendarNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count observações sobre este calendário',
      one: '1 observação sobre este calendário',
    );
    return '$_temp0';
  }

  @override
  String get planShowAll => 'Mostrar tudo';

  @override
  String get planNothingOnDay => 'Nada neste dia.';

  @override
  String get planDoneReminder => 'Concluir este lembrete';

  @override
  String get planEmptyHeadline => 'Nada com data ainda.';

  @override
  String get planEmptyBody =>
      'Tudo o que tem data aparece aqui — datas de prova, tarefas com prazo, lembretes e seu horário, se você assinar um.';

  @override
  String get planSetExam => 'Definir uma data de prova';

  @override
  String get planAddReminder => 'Adicionar um lembrete';

  @override
  String get planSubscribe => 'Assinar um horário';

  @override
  String get planAddDate => 'Adicionar uma data';

  @override
  String get planAddDateMenu => 'Adicionar uma data…';

  @override
  String get planMenuReminder => 'Lembrete…';

  @override
  String get planMenuExam => 'Data da prova…';

  @override
  String get planMenuTask => 'Prazo nesta página…';

  @override
  String get planMenuSubscribe => 'Assinar um horário…';

  @override
  String get planSettings => 'Configurações do planejador';

  @override
  String get planChangeTimetable => 'Alterar o horário…';

  @override
  String get planAlerts => 'Alertas antes das aulas…';

  @override
  String get planRemoveTimetable => 'Remover o horário';

  @override
  String get planCalendarNotesMenu => 'Observações sobre este calendário…';

  @override
  String get planTimetable => 'Horário';

  @override
  String planRefreshError(String name, String error) {
    return '$name — $error. Atualizar';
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
  String get planGoToNote => 'Ir para a nota';

  @override
  String get planMoveToday => 'Mover para hoje';

  @override
  String get planMoveTomorrow => 'Mover para amanhã';

  @override
  String get planMoveWeek => 'Adiar uma semana';

  @override
  String get planPickDateMenu => 'Escolher uma data…';

  @override
  String get planDeleteReminder => 'Excluir lembrete';

  @override
  String get planClearDate => 'Limpar a data';

  @override
  String get planReadOnly => 'Do seu calendário — somente leitura';

  @override
  String get planWhichSection => 'Qual seção?';

  @override
  String get planTagFirst =>
      'Marque primeiro uma linha nesta página — depois ela poderá ter um prazo.';

  @override
  String get planWhichLine => 'Qual linha recebe o prazo?';

  @override
  String get planEmptyLine => '(linha vazia)';

  @override
  String get planDueDate => 'Prazo';

  @override
  String planReminderSet(String time, String when) {
    return 'Lembrete para $time $when. O Openote vai avisar se estiver aberto — e contar se não estava.';
  }

  @override
  String get planTimetableAdded =>
      'Horário adicionado. Ele é atualizado quando o Openote abre.';

  @override
  String planCouldNotLoad(String error) {
    return 'Não foi possível carregar esse calendário: $error';
  }

  @override
  String get planAboutCalendar => 'Sobre este calendário';

  @override
  String get planAboutCalendarBody =>
      'O Openote lê as partes comuns de um arquivo de calendário. O que ele não conseguiu ler — ou não exatamente — aparece aqui em vez de ser descartado sem aviso. Os horários aparecem no fuso horário do seu dispositivo.';

  @override
  String get planPickDate => 'Escolher uma data';

  @override
  String get planSnooze => 'Adiar';

  @override
  String get planSnooze10 => '10 minutos';

  @override
  String get planSnoozeHour => 'Uma hora';

  @override
  String get planSnoozeEvening => 'Hoje à noite (3 horas)';

  @override
  String get planSnoozeTomorrow => 'Amanhã';

  @override
  String get planRemindMe => 'Lembrar-me';

  @override
  String get planReminderHint => 'Voltar à demonstração do 2.7';

  @override
  String get planIn30 => 'Em 30 min';

  @override
  String get planInHour => 'Em uma hora';

  @override
  String get planThisEvening => 'Hoje à noite';

  @override
  String get planTomorrowMorning => 'Amanhã de manhã';

  @override
  String get planNudgeNote =>
      'O Openote avisa enquanto está aberto. Se estava fechado na hora, o lembrete fica esperando na próxima vez que você abrir.';

  @override
  String get planSubscribeTitle => 'Assinar um calendário';

  @override
  String get planSubscribeBody =>
      'Cole o endereço do calendário do horário da sua universidade, do Google Agenda, do Outlook ou do Calendário da Apple. Normalmente termina em .ics, e é a única coisa que o Openote vê — sem login e sem acesso à sua conta.';

  @override
  String get planReadOnlyNote =>
      'Somente leitura, em um sentido: o Openote mostra seu horário ao lado das notas e nunca escreve nada nele.';

  @override
  String get planSubscribeButton => 'Assinar';

  @override
  String get planNow => 'Agora';

  @override
  String get planNext => 'Próximo';

  @override
  String get planThen => 'Depois';

  @override
  String get planUntitledEvent => '(evento sem título)';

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
      'O código é executado no seu dispositivo e não fica totalmente isolado. Execute apenas código que você entende e em que confia.';

  @override
  String get runWarningRun => 'Executar';

  @override
  String get runWarningDontRun => 'Não executar';

  @override
  String get runWarningDontShow => 'Não mostrar novamente';

  @override
  String get studyGettingReady => 'Preparando seus cartões…';

  @override
  String get studyGettingReadyNote =>
      'Isso acontece só uma vez por caderno e leva só um momento.';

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
    return 'Caderno movido para $path. Abra o Openote no outro dispositivo e adicione-o a partir da mesma pasta.';
  }

  @override
  String get syncMovedTitle => 'Movido – falta uma coisa';

  @override
  String syncMovedBody(String folder) {
    return 'O seu caderno está agora em $folder e os seus outros dispositivos podem buscá-lo na mesma pasta.';
  }

  @override
  String syncMovedCaveatNote(String folder) {
    return 'O Openote não pode alterar essa definição por si: pertence ao $folder, não ao Openote. Sem ela, as suas notas podem não abrir sem ligação.';
  }

  @override
  String get syncOpenFolder => 'Abrir pasta';

  @override
  String get syncGotIt => 'Entendi';

  @override
  String syncCouldNotOpen(String path) {
    return 'Não foi possível abrir $path';
  }

  @override
  String get syncPickerConfirm => 'Sincronizar aqui';

  @override
  String get syncPhonePickerFailed =>
      'Não foi possível abrir o seletor de pastas neste telemóvel.';

  @override
  String get syncStarting => 'A iniciar…';

  @override
  String get syncDriveDone =>
      'Feito. Este caderno está no seu Google Drive e vai manter-se atualizado.';

  @override
  String get syncDriveKeepTitle => 'Guardar este caderno no Google Drive';

  @override
  String get syncDriveKeepBody =>
      'Escolha uma pasta no seu Google Drive e toque em «Usar esta pasta». O Openote cria lá dentro uma pasta para este caderno e mantém-na atualizada, para o poder abrir nos seus outros dispositivos. Sem iniciar sessão.';

  @override
  String get syncWorking => 'A trabalhar…';

  @override
  String get syncChooseDriveFolder => 'Escolher uma pasta do Drive';

  @override
  String get syncNotOnDriveYet => 'Ainda não está no Drive';

  @override
  String get syncInGoogleDrive => 'No Google Drive';

  @override
  String get syncDriveFailedBody =>
      'As suas alterações estão seguras neste telemóvel. Serão enviadas assim que o Drive estiver acessível.';

  @override
  String get syncCheckingDrive => 'A verificar o Drive…';

  @override
  String syncDriveAllIn(String when) {
    return 'Tudo o que está neste telemóvel está no Drive. Verificado $when.';
  }

  @override
  String syncDevicesEdited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dispositivos editaram este caderno no último mês.',
      one: '1 dispositivo editou este caderno no último mês.',
    );
    return '$_temp0';
  }

  @override
  String get syncDriveOpenOnComputer =>
      'Para o abrir noutro dispositivo: abra lá a lista de cadernos e escolha Abrir. O Openote encontra-o na sua pasta do Google Drive.';

  @override
  String get syncCheckDriveNow => 'Verificar o Drive agora';

  @override
  String get syncBackUpHere => 'Cópia de segurança aqui';

  @override
  String get syncMirrorHere => 'Espelhar aqui';

  @override
  String get syncTitleSyncing => 'A sincronizar';

  @override
  String get syncTitleSetUp => 'Sincronizar este caderno';

  @override
  String get syncIntro =>
      'O Openote sincroniza através de uma pasta que a sua nuvem já mantém em dia: sem conta, sem iniciar sessão e sem acesso ao resto do seu armazenamento. Cada dispositivo só escreve o seu próprio ficheiro, por isso os seus dispositivos nunca criam uma cópia em conflito.';

  @override
  String get syncMoveElsewhereHeading => 'Movê-lo para outro sítio';

  @override
  String get syncNoCloudFolders =>
      'Nenhuma pasta na nuvem encontrada. Se usa Drive, OneDrive, iCloud, Dropbox, Nextcloud ou Syncthing, instale primeiro a respetiva aplicação de dispositivo, ou escolha abaixo qualquer pasta (uma partilha de rede ou uma pen USB também serve).';

  @override
  String get syncChooseFolder => 'Escolher uma pasta…';

  @override
  String get syncGitTitle => 'Sincronizar com git';

  @override
  String get syncGitLocalOnly => 'Ativado – só este dispositivo';

  @override
  String get syncCopiesTitle => 'Cópias adicionais';

  @override
  String get syncCopiesNone => 'Nenhuma';

  @override
  String syncCopiesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count configuradas',
      one: '1 configurada',
    );
    return '$_temp0';
  }

  @override
  String get syncFilesTitle => 'Onde estão os ficheiros';

  @override
  String get syncFilesSubtitle => 'Tamanhos, caminhos e restos';

  @override
  String get syncAutoPull => 'Obter alterações automaticamente';

  @override
  String get syncAutoPullHint =>
      'Vigia as alterações dos outros dispositivos e incorpora-as.';

  @override
  String get syncWatching => 'A vigiar este caderno.';

  @override
  String get syncNothingArrived => 'Ainda não chegou nada.';

  @override
  String syncLastChangeSeen(String when) {
    return 'Última alteração vista $when.';
  }

  @override
  String syncLastPull(String when, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Última receção $when ($count alterações).',
      one: 'Última receção $when (1 alteração).',
    );
    return '$_temp0';
  }

  @override
  String syncNotWatching(String reason) {
    return 'Sem vigiar: $reason.';
  }

  @override
  String get syncWhyNotLogOff =>
      'o registo de alterações está desativado nesta versão';

  @override
  String get syncWhyNotSwitchedOff =>
      'obter alterações automaticamente está desativado, abaixo';

  @override
  String get syncWhyNotNoNotebook => 'nenhum caderno está aberto';

  @override
  String get syncWhyNotNoLog =>
      'este caderno ainda não tem registo de alterações';

  @override
  String get syncWhyNotNoOps =>
      'este caderno ainda não tem pasta de alterações; aparece ao guardar pela primeira vez';

  @override
  String get syncWhyNotUnwatchable => 'não foi possível vigiar a pasta';

  @override
  String get syncOwnServer =>
      'Tem o seu próprio servidor? Aponte o Syncthing, o Nextcloud ou uma tarefa rsync para a mesma pasta: serve qualquer coisa que copie ficheiros.';

  @override
  String get syncAddNotebook => 'Adicionar um caderno…';

  @override
  String syncWorkingFileTitle(String folder) {
    return 'Este caderno guarda um ficheiro de trabalho em $folder';
  }

  @override
  String syncWorkingFileBody(String folder) {
    return 'O Openote usa esse ficheiro para abrir este caderno rapidamente. Não são as notas em si, e deve ficar neste dispositivo: enquanto o $folder o copia, o Openote pode estar a escrever nele, o que pode danificar o caderno.\n\nMovê-lo para fora não muda nada que se veja. As suas notas ficam no $folder e continuam a sincronizar com os seus outros dispositivos exatamente como agora.';
  }

  @override
  String syncMoveWorkingFileOut(String folder) {
    return 'Tirar o ficheiro de trabalho do $folder';
  }

  @override
  String get syncWorkingFileDetails =>
      'O contentor é uma base de dados SQLite em modo WAL. Os ficheiros auxiliares -wal e -shm são replicados independentemente do ficheiro principal, por isso um cliente que os copie dessincronizados pode produzir uma base de dados rasgada que mesmo assim passa no PRAGMA integrity_check (ADR-0006 §2). Mover copia o ficheiro para o seu espaço de trabalho, faz primeiro o checkpoint do WAL, compara o SHA-256 das duas cópias e só então apaga o original e os auxiliares. A pasta .onotebook não é tocada.';

  @override
  String get syncWorkingFileMoved =>
      'Feito: o ficheiro de trabalho voltou a este dispositivo e as suas notas continuam a sincronizar.';

  @override
  String syncInYourFolder(String folder) {
    return 'Na sua pasta do $folder';
  }

  @override
  String get syncNoOtherDevice =>
      'Nenhum outro dispositivo o buscou ainda: instale lá o Openote e abra-o a partir da mesma pasta.';

  @override
  String get syncMoveElsewhere => 'Mover para outro sítio';

  @override
  String get syncMirrorsIntro =>
      'Um espelho mantém uma cópia atualizada noutro sítio; uma cópia de segurança guarda os últimos dez instantâneos datados. Ambos vão num só sentido e nunca são lidos de volta, por isso pode apontá-los para uma segunda nuvem, um NAS ou uma pen USB sem risco de dois dispositivos disputarem o mesmo ficheiro.';

  @override
  String syncBackupKeeps(int count) {
    return 'Cópia de segurança · guarda $count';
  }

  @override
  String get syncMirror => 'Espelho';

  @override
  String syncMirrorUnreachable(String reason) {
    return 'Não foi possível chegar lá na última tentativa: $reason';
  }

  @override
  String get syncRemoveCopy => 'Remover';

  @override
  String get syncAddMirror => 'Adicionar um espelho…';

  @override
  String get syncAddBackup => 'Adicionar uma cópia de segurança…';

  @override
  String syncCopiedTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copiado para $count sítios.',
      one: 'Copiado para 1 sítio.',
    );
    return '$_temp0';
  }

  @override
  String syncCopiesUnreachable(int bad, int total) {
    return 'Não foi possível chegar a $bad de $total – veja a lista acima.';
  }

  @override
  String get syncRunNow => 'Executar agora';

  @override
  String get syncUse => 'Usar';

  @override
  String get syncWhereLives => 'Onde vive este caderno';

  @override
  String get syncMeasuring => 'A medir…';

  @override
  String get syncRowNotes => 'Notas';

  @override
  String get syncRowLog => 'Registo';

  @override
  String syncMediaIncluded(String size) {
    return 'incluindo $size de vídeo e gravações que copiou';
  }

  @override
  String syncStateSyncs(String folder) {
    return 'O registo está na sua pasta do $folder, por isso este caderno chega aos seus outros dispositivos.';
  }

  @override
  String syncStateHalf(String folder) {
    return 'O ficheiro de notas está na sua pasta do $folder, mas o registo não, por isso é reenviado a cada gravação sem sincronizar de facto. Use «Mover para outro sítio» acima para colocar os dois no lugar.';
  }

  @override
  String syncStateGit(String remote) {
    return 'As notas são enviadas para $remote. O ficheiro de trabalho fica de propósito neste dispositivo: dois dispositivos a partilhar um é o que o registo evita.';
  }

  @override
  String get syncStateLocal =>
      'Ambos estão só neste dispositivo. Escolha uma pasta acima para sincronizar este caderno.';

  @override
  String get syncCompacting => 'A compactar…';

  @override
  String get syncReclaimSpace => 'Recuperar espaço';

  @override
  String get syncCouldNotTidy => 'Não foi possível arrumar';

  @override
  String get syncNothingToReclaim => 'Nada a recuperar';

  @override
  String syncReclaimed(String size) {
    return '$size recuperados';
  }

  @override
  String get syncFindLeftovers => 'Procurar restos…';

  @override
  String get syncConvertingInk => 'A converter a escrita à mão…';

  @override
  String syncShrinkInk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Reduzir a escrita à mão em $count páginas',
      one: 'Reduzir a escrita à mão em 1 página',
    );
    return '$_temp0';
  }

  @override
  String get syncCheckVideos => 'Procurar vídeos que já não usa…';

  @override
  String get syncStorageUndo =>
      'Voltar à forma antiga de guardar este caderno…';

  @override
  String get syncStorageUpdate =>
      'Atualizar a forma como este caderno é guardado…';

  @override
  String get syncStorageUpdated =>
      'Feito. Este caderno guarda agora o ficheiro de trabalho à parte neste dispositivo, e as suas notas estão na pasta ao lado como antes.';

  @override
  String get syncStorageReverted =>
      'Feito. Este caderno voltou a ser guardado da forma antiga.';

  @override
  String get syncUpdateTitle =>
      'Atualizar a forma como este caderno é guardado?';

  @override
  String get syncUpdateBody =>
      'O Openote guarda duas coisas para cada caderno: as suas notas, na pasta do próprio caderno, e um ficheiro de trabalho que usa para as abrir depressa.\n\nIsto arruma o ficheiro de trabalho no sítio certo, fora de vista e só neste dispositivo, e torna-o algo que o Openote pode sempre voltar a criar a partir das suas notas. Primeiro verifica que as suas notas descrevem mesmo tudo o que há neste caderno, e para sem alterar nada se não for o caso.\n\nO que fica igual: cada página, imagem, desenho, ficheiro e gravação, a reciclagem e a partilha com os seus outros dispositivos.\n\nO que perde: as cópias automáticas de cada página que o Openote fazia a cada dez minutos. Anular, a reciclagem e as suas cópias de segurança não são afetados.\n\nPode voltar atrás neste mesmo painel mais tarde, exceto essas cópias automáticas, que desaparecem de vez.';

  @override
  String get syncNotNow => 'Agora não';

  @override
  String get syncUpdateIt => 'Atualizar';

  @override
  String get syncUndoTitle => 'Voltar à forma antiga?';

  @override
  String get syncUndoBody =>
      'Isto devolve o ficheiro de trabalho do caderno ao sítio onde um Openote mais antigo o procura, e volta a pôr lá dentro a sua própria cópia de cada imagem e desenho.\n\nAs suas notas não mudam. As cópias automáticas de cada página que a atualização removeu não podem voltar: foram apagadas nessa altura, não agora.';

  @override
  String get syncPutBack => 'Repor';

  @override
  String get syncCheckingPictures => 'A verificar as suas imagens…';

  @override
  String get syncTidyPictures => 'Deixar de guardar as imagens em duplicado…';

  @override
  String syncPicturesDone(String size, int count) {
    return 'Feito. $size libertados, e todas as $count imagens e desenhos estão seguros na pasta deste caderno.';
  }

  @override
  String get syncTidyTitle => 'Deixar de guardar as imagens em duplicado?';

  @override
  String get syncTidyBody =>
      'Cada imagem e desenho deste caderno está guardado duas vezes neste momento: uma dentro do ficheiro de notas e outra na pasta do próprio caderno, ao lado.\n\nO Openote vai remover a cópia dentro do ficheiro de notas. A da pasta do caderno fica: é para ela que as suas notas apontam, é a que chega aos seus outros dispositivos e a que as suas cópias de segurança copiam.\n\nVerifica primeiro cada imagem, e para sem alterar nada se uma só não estiver segura nessa pasta. Se algum dia precisar da segunda cópia, o Openote pode voltar a pô-la lá.';

  @override
  String get syncRemoveExtraCopy => 'Remover a cópia extra';

  @override
  String get syncNotCreatedYet => 'ainda não criado';

  @override
  String get syncThisComputer => 'este dispositivo';

  @override
  String get syncOpenContainingFolder => 'Abrir a pasta que o contém';

  @override
  String get syncLookingThroughNotes => 'A percorrer as suas notas…';

  @override
  String get syncVideosAllUsed =>
      'Todos os vídeos deste caderno ainda são usados nalgum sítio. Nada a libertar.';

  @override
  String syncVideosUnused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count vídeos para os quais nada aponta',
      one: '1 vídeo para o qual nada aponta',
    );
    return '$_temp0';
  }

  @override
  String get syncVideosCaveat =>
      'Um vídeo que ainda está numa página, nos seus itens apagados, numa versão anterior de uma página, num modelo ou em uso noutro dos seus dispositivos não é tocado. Nem os vídeos adicionados no último mês. Apagar estes não pode ser anulado.';

  @override
  String syncFreed(String size) {
    return '$size libertados';
  }

  @override
  String syncDeleteVideos(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Apagar $count vídeos ($size)',
      one: 'Apagar 1 vídeo ($size)',
    );
    return '$_temp0';
  }

  @override
  String get syncLooking => 'A procurar…';

  @override
  String get syncNoLeftovers =>
      'Não foram encontrados ficheiros de caderno sobrantes.';

  @override
  String syncLeftovers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ficheiros sobrantes para os quais nada aponta',
      one: '1 ficheiro sobrante para o qual nada aponta',
    );
    return '$_temp0';
  }

  @override
  String get syncSharedFolder => 'pasta partilhada';

  @override
  String get syncLeftoversCaveat =>
      'Os ficheiros numa pasta partilhada não são tocados: podem pertencer a outro dispositivo. Abra a pasta para os rever.';

  @override
  String syncReclaimedToast(String size) {
    return '$size recuperados';
  }

  @override
  String syncDeleteLeftovers(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Apagar $count neste dispositivo ($size)',
      one: 'Apagar 1 neste dispositivo ($size)',
    );
    return '$_temp0';
  }

  @override
  String get syncGitPublicKey =>
      'Essa é a metade pública de uma chave. Escolha o ficheiro com o mesmo nome mas sem «.pub» no fim.';

  @override
  String get syncGitMissing =>
      'O git não está instalado neste dispositivo, por isso isto não está disponível aqui. Basta instalá-lo a partir de git-scm.com.';

  @override
  String get syncGitIntro =>
      'Guarda este caderno num repositório git e envia-o enquanto trabalha. As suas notas vão; o ficheiro de trabalho que o Openote guarda neste dispositivo não.';

  @override
  String get syncGitSwitch => 'Sincronizar este caderno com git';

  @override
  String get syncGitOrExisting => 'ou use um repositório que já tenha';

  @override
  String get syncGitRemoteLabel => 'Endereço remoto';

  @override
  String get syncGitRemoteHelper =>
      'Deixe vazio para manter um histórico só neste dispositivo';

  @override
  String get syncGitUsualKey => 'A usar a chave habitual deste dispositivo';

  @override
  String get syncGitOtherKey => 'Usar outra chave…';

  @override
  String get syncGitChange => 'Alterar…';

  @override
  String get syncGitUsualKeyBack => 'Voltar à chave habitual';

  @override
  String get syncGitKeyNote =>
      'Só é preciso se estas notas estiverem num servidor onde entra com um utilizador diferente do resto do seu trabalho.';

  @override
  String get syncGitSyncing => 'A sincronizar…';

  @override
  String get syncGitSyncNow => 'Sincronizar agora';

  @override
  String syncGitSignedIn(String login) {
    return 'Sessão iniciada no GitHub como $login. O Openote guarda o token no armazenamento de palavras-passe deste dispositivo e envia-o só ao GitHub: nunca é escrito num ficheiro simples, no caderno ou no seu repositório.';
  }

  @override
  String get syncGitNoPassword =>
      'O Openote nunca pede a sua palavra-passe: usa o git que já está neste dispositivo com o início de sessão que configurou. Se um envio precisar de credenciais que não configurou, di-lo-á aqui em vez de parecer funcionar.';

  @override
  String get syncGhTitle => 'Pôr este caderno no GitHub';

  @override
  String get syncGhIntro =>
      'O Openote pode criar o repositório e enviar para ele por si. Primeiro precisa de um token do GitHub: uma página, uma só vez.';

  @override
  String syncGhNoBrowser(String url) {
    return 'O Openote não conseguiu abrir o seu navegador. Vá a $url e crie lá um token.';
  }

  @override
  String get syncGhConnect => 'Ligar o GitHub';

  @override
  String get syncGhPasteSteps =>
      'Na página que acabou de abrir, desça até ao fim e carregue em «Generate token»; depois copie-o e cole-o aqui. O Openote só pediu a permissão «repo».';

  @override
  String get syncGhPasteLabel => 'Cole o seu token';

  @override
  String get syncGhChecking => 'A verificar…';

  @override
  String get syncGhConnectButton => 'Ligar';

  @override
  String get syncGhRepoName => 'Nome do repositório';

  @override
  String get syncGhPrivate => 'Mantê-lo privado';

  @override
  String get syncGhPrivateYes => 'Só você o pode ver';

  @override
  String get syncGhPublicWarn =>
      'QUALQUER PESSOA NA INTERNET PODERÁ LER ESTAS NOTAS';

  @override
  String get syncGhCreate => 'Criar e enviar';

  @override
  String get syncGhSignOut => 'Terminar sessão';

  @override
  String get syncNameSaveFailed =>
      'O Openote não conseguiu guardar esse nome. As suas notas não são afetadas.';

  @override
  String get syncNameLabel => 'Como devem os outros chamar a este dispositivo?';

  @override
  String get syncNameNote =>
      'As alterações que fizer aparecem com este nome, por isso todos os que partilham o caderno o podem ver.';

  @override
  String get cloudCaveatGoogleDrive =>
      'O Google Drive transfere os ficheiros a pedido. Ative «Disponível offline» na pasta do caderno para que as suas notas funcionem sem ligação.';

  @override
  String get cloudCaveatOneDrive =>
      'Os Ficheiros a Pedido do OneDrive podem deixar ficheiros como marcadores. Clique com o botão direito na pasta do caderno ▸ «Manter sempre neste dispositivo».';

  @override
  String get cloudCaveatICloud =>
      'O iCloud pode retirar ficheiros que julga não usados. Se um caderno parecer vazio passado algum tempo, abra a pasta no Finder para o recuperar.';

  @override
  String get cloudCaveatDropbox =>
      'Se usa o Smart Sync do Dropbox, defina a pasta do caderno como «Local».';

  @override
  String get cloudCaveatSelfHosted =>
      'Boa escolha para alojamento próprio: tudo fica em dispositivos que controla.';

  @override
  String get nbdDifferentFolder => 'Outra pasta…';

  @override
  String get nbdMoveFolder => 'Mover para outra pasta…';

  @override
  String get nbdBackups => 'Cópias de segurança';

  @override
  String get nbdAdvanced => 'Avançado';

  @override
  String get nbdGitOpenFirst => 'Abra este caderno para configurar o git.';

  @override
  String get nbdOnlyHere => 'Só neste dispositivo';

  @override
  String get nbdOnlyHereHint =>
      'Ponha-o numa pasta na nuvem para o manter em dia nos seus outros dispositivos.';

  @override
  String nbdDuplicateFailed(String reason) {
    return 'Não foi possível duplicar esse caderno: $reason';
  }

  @override
  String get nbdYourCloud => 'a sua nuvem';

  @override
  String nbdRemoveBody(String service) {
    return 'Fica no $service e nos seus outros dispositivos, e aparece em «Encontrados na sua nuvem», onde o pode voltar a abrir.';
  }

  @override
  String get nbdOnlyNotebook =>
      'É o seu único caderno aqui. Adicione primeiro outro.';

  @override
  String get nbdRefuseUnsaved =>
      'O Openote não conseguiu guardar as suas últimas alterações, por isso o caderno continua aqui. Nada foi removido.';

  @override
  String nbdRefuseUnsent(String service) {
    return 'As suas últimas alterações ainda não chegaram ao $service, por isso o caderno continua aqui. Tente de novo quando tiver ligação.';
  }

  @override
  String get nbdRefuseNotCloud =>
      'Este caderno não está numa pasta na nuvem, por isso não haveria de onde o voltar a abrir. Continua aqui.';

  @override
  String nbdBinTitle(String title) {
    return 'Mover «$title» para a reciclagem?';
  }

  @override
  String nbdBinBody(int days) {
    return 'Vai para a reciclagem. Pode restaurá-lo durante $days dias.';
  }

  @override
  String nbdBinBodyShared(int days, String service) {
    return 'Vai para a reciclagem deste dispositivo, onde o pode restaurar durante $days dias. Fica no $service e nos seus outros dispositivos até o apagar de vez, em todo o lado, a partir da reciclagem.';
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
  String get nbmWhereLooks => 'Onde o Openote procura cadernos';

  @override
  String get nbmLooksIntro =>
      'O Openote só procura nas pastas marcadas. Desmarcar uma pasta só deixa de procurar lá; nada na pasta muda.';

  @override
  String get nbmAddFolder => 'Adicionar uma pasta…';

  @override
  String get nbmThisComputerOnly => 'Só este dispositivo';

  @override
  String get nbmHidden => 'Oculto da barra lateral';

  @override
  String get nbmCheck => 'Verificar cadernos';

  @override
  String get nbmAdd => 'Adicionar um caderno';

  @override
  String get nbmNewEmpty => 'Novo caderno vazio';

  @override
  String get nbmOpenFolder => 'Abrir um a partir de uma pasta…';

  @override
  String get nbmImportFrom => 'Importar de';

  @override
  String get nbmKeepLargest => 'o maior, guarde este';

  @override
  String get nbmOpenNow => 'aberto agora';

  @override
  String get settingsNotebooks => 'Cadernos e sincronização';

  @override
  String get settingsNotebooksHint =>
      'Onde vive cada caderno e como se sincroniza.';

  @override
  String get navNotebooksHeader => 'Cadernos';

  @override
  String get navNotebookDetails => 'Sincronização e armazenamento…';

  @override
  String get navHideNotebook => 'Ocultar caderno';

  @override
  String get navShowNotebook => 'Mostrar caderno';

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
  String get navNotebooksPlace => 'Cadernos…';

  @override
  String get navRevealHidden => 'Mostrar cadernos ocultos';

  @override
  String get navTuckHidden => 'Voltar a ocultar os cadernos ocultos';

  @override
  String get navHidePages => 'Recolher o navegador';

  @override
  String get navShowPages => 'Mostrar as páginas';

  @override
  String get nbmDragToReorder => 'Arraste para mudar a ordem';

  @override
  String get nbdSpaceTitle => 'Ficheiros e espaço';

  @override
  String nbdSpaceTotal(String size) {
    return '$size no total';
  }

  @override
  String get nbdPartFiles => 'Imagens, PDFs e ficheiros';

  @override
  String get nbdPartVideos => 'Vídeos e gravações';

  @override
  String get nbdPartChanges =>
      'Cada alteração, para o histórico e a sincronização';

  @override
  String get nbdPartPages => 'Páginas, prontas a abrir';

  @override
  String get nbdSpaceKeep =>
      'Tudo isto faz parte do caderno. Apagar qualquer parte à mão faria perder notas.';

  @override
  String nbdHalfSynced(String folder) {
    return 'Só uma parte deste caderno está em $folder, por isso não está a sincronizar. Mova-o para outra pasta para resolver.';
  }

  @override
  String get nbdTidyUp => 'Arrumar';

  @override
  String get nbdBackupsIntro =>
      'Um espelho é uma cópia atualizada noutro sítio; uma cópia de segurança guarda as dez últimas cópias datadas. O Openote só escreve nelas e nunca as lê.';

  @override
  String get nbdServerHeading => 'O seu próprio servidor';

  @override
  String get nbdOwnServer =>
      'Aponte o Syncthing, o Nextcloud ou o rsync para a pasta do caderno. Serve qualquer coisa que copie ficheiros.';

  @override
  String get nbdLocations => 'Localizações exatas';

  @override
  String get nbdLocFile => 'Ficheiro do caderno';

  @override
  String get nbdLocFolder => 'Alterações, imagens e ficheiros';

  @override
  String get nbdStorageHeading => 'Armazenamento';

  @override
  String get expTitle => 'Exportar';

  @override
  String get expScopePage => 'Página';

  @override
  String get expScopeSection => 'Secção';

  @override
  String get expScopeGroup => 'Grupo';

  @override
  String get expScopeNotebook => 'Caderno';

  @override
  String expWholePageGroup(int count) {
    return 'Todo o grupo de páginas, $count páginas';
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
      'Ficheiros simples num zip. Sem escrita à mão nem desenhos.';

  @override
  String get expOpenote => 'Ficheiro Openote';

  @override
  String get expOpenoteLine =>
      'Abre como um caderno novo no Openote. Não fica nada de fora.';

  @override
  String get expMore => 'Mais formatos para uma página';

  @override
  String get expSave => 'Escolher onde guardar…';

  @override
  String get expNothing => 'Aqui não há nada para exportar.';

  @override
  String expLockedOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas com código ficam de fora porque estão bloqueadas.',
      one: '1 página com código fica de fora porque está bloqueada.',
    );
    return '$_temp0';
  }

  @override
  String get expMissing =>
      'Algumas imagens ou ficheiros ainda estão a chegar da nuvem, por isso a cópia não os tem.';

  @override
  String expWorking(int done, int total) {
    return 'A exportar… página $done de $total';
  }

  @override
  String get navMenuExport => 'Exportar…';

  @override
  String get nbmOpenCopy => 'Abrir um ficheiro Openote…';

  @override
  String copyArrived(String title) {
    return '«$title» foi aberto como um caderno novo.';
  }

  @override
  String get copyUnreadable =>
      'Isso não é um ficheiro Openote, ou está danificado. Não foi adicionado nada.';

  @override
  String get copyNewer =>
      'Esse ficheiro foi criado por um Openote mais recente. Atualize o Openote para o abrir.';

  @override
  String get copyEmpty =>
      'Esse ficheiro não tem páginas. Não foi adicionado nada.';
}
