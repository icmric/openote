// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class LZh extends L {
  LZh([String locale = 'zh']) : super(locale);

  @override
  String get drawSpace => '空白';

  @override
  String get barToolSpace => '向下或向旁边拖动以腾出空间。往回拖动即可收回。';

  @override
  String atomNewerVersion(String version) {
    return '由 Openote $version 创建';
  }

  @override
  String get atomNewerVersionUnknown => '由较新版本的 Openote 创建';

  @override
  String get atomUpdateToView => '请更新 Openote 以查看';

  @override
  String get barBackToEquation => '返回公式工具';

  @override
  String barBadgeCount(int count) {
    return '$count';
  }

  @override
  String barBold(String keys) {
    return '加粗 ($keys)';
  }

  @override
  String get barBulletList => '项目符号列表';

  @override
  String get barCheckbox => '复选框';

  @override
  String get barClickIntoTextBox => '请先点进文本框';

  @override
  String get barDueDateChange => '修改到期日';

  @override
  String get barDueDateClear => '清除到期日';

  @override
  String get barDueDatePickerConfirm => '设定';

  @override
  String get barDueDatePickerTitle => '到期日';

  @override
  String get barDueDateSet => '到期日';

  @override
  String get barEquationBadge => '公式';

  @override
  String get barEraserSplit => '只擦掉擦过的地方';

  @override
  String get barEraserWhole => '整笔擦除';

  @override
  String get barEscWhenDone => '完成后按 Esc';

  @override
  String get barExport => '导出';

  @override
  String get barExportCanvas => 'Obsidian Canvas (.canvas)';

  @override
  String get barExportInk => '仅绘图 (.inkml)';

  @override
  String get barExportPdfPicture => 'PDF（图片）';

  @override
  String get barExportPrint => '打印';

  @override
  String get barFindOnPage => '在页面中查找';

  @override
  String barFindOnPageTip(String keys) {
    return '在页面中查找 ($keys)';
  }

  @override
  String get barFontSizeDefault => '默认';

  @override
  String barFontSizePt(String size) {
    return '$size pt';
  }

  @override
  String get barHeading1 => '标题 1';

  @override
  String get barHighlight => '高亮';

  @override
  String get barInkColourTitle => '笔的颜色';

  @override
  String get barInkHighlighterColourTitle => '荧光笔的颜色';

  @override
  String get barInkMoreColours => '更多颜色';

  @override
  String get barInkPickColour => '从页面上拾取颜色';

  @override
  String get barInkPickingHint => '点击页面即可拾取颜色。';

  @override
  String get barInlineCode => '行内代码';

  @override
  String barItalic(String keys) {
    return '斜体 ($keys)';
  }

  @override
  String get barLassoHint => '圈住绘图即可选中';

  @override
  String get barNumberedList => '编号列表';

  @override
  String get barPageOverview => '页面总览';

  @override
  String get barPlanner => '日程';

  @override
  String barPlannerOverdue(int count) {
    return '日程：今天或已逾期 $count 项';
  }

  @override
  String barPlannerToday(int count) {
    return '日程：今天 $count 项';
  }

  @override
  String get barQuote => '引用';

  @override
  String barRedo(String keys) {
    return '重做 ($keys)';
  }

  @override
  String barRemindersWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条提醒',
    );
    return '$_temp0等待处理';
  }

  @override
  String barSaveFailed(String reason) {
    return '无法保存文件。$reason';
  }

  @override
  String get barSettings => '设置';

  @override
  String get barStrikethrough => '删除线';

  @override
  String get barStudy => '回顾';

  @override
  String barStudyDue(int due, int total, String countdown) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total 张记忆卡',
    );
    return '本节共 $_temp0，其中 $due 张待复习$countdown';
  }

  @override
  String get barStudyEmpty => '把一行标记为“问题”或“定义”即可制作记忆卡';

  @override
  String barStudyDeadlineCountdown(String when) {
    return ' · 截止 $when';
  }

  @override
  String get barTabDraw => '绘图';

  @override
  String get barTabHome => '开始';

  @override
  String get barTabInsert => '插入';

  @override
  String get barTabPage => '页面';

  @override
  String get barTagLine => '标记这一行';

  @override
  String barTagged(String tags) {
    return '已标记：$tags';
  }

  @override
  String get barTextColour => '文字颜色';

  @override
  String get barTextFont => '字体';

  @override
  String get barTextSize => '文字大小';

  @override
  String get barToolEraser => '橡皮擦 (E)';

  @override
  String get barToolHighlighter => '荧光笔 (H)';

  @override
  String get barToolLasso => '套索';

  @override
  String get barToolPen => '钢笔 (P)';

  @override
  String get barToolSelect => '选择 (V)';

  @override
  String get barToolText => '文字 (T)';

  @override
  String barUnderline(String keys) {
    return '下划线 ($keys)';
  }

  @override
  String barUndo(String keys) {
    return '撤销 ($keys)';
  }

  @override
  String canvasDeleteSelection(String keys) {
    return '删除 ($keys)';
  }

  @override
  String canvasGroupSelection(String keys) {
    return '组合 ($keys)';
  }

  @override
  String canvasUngroupSelection(String keys) {
    return '取消组合 ($keys)';
  }

  @override
  String get commandNotInDemo => '网页演示版中不可用';

  @override
  String get commonBack => '上一步';

  @override
  String get commonCancel => '取消';

  @override
  String get commonClose => '关闭';

  @override
  String get commonCopy => '复制';

  @override
  String get commonDetailsAdvanced => '详细信息（进阶）';

  @override
  String get commonDone => '完成';

  @override
  String get commonNext => '下一步';

  @override
  String get commonOff => '关';

  @override
  String get commonOn => '开';

  @override
  String get commonOpen => '打开';

  @override
  String get commonSkip => '跳过';

  @override
  String importBringingIn(String name, int done, int total) {
    return '正在导入“$name”：$done / $total 页…';
  }

  @override
  String get importCancelledLabel => '导入已取消。';

  @override
  String importDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已导入 $count 页。',
    );
    return '$_temp0';
  }

  @override
  String importDoneButLost(int count, String detail) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已导入 $count 个页面。未导入：$detail。',
    );
    return '$_temp0';
  }

  @override
  String get importEmptyNotebook => '该笔记本没有页面。';

  @override
  String get importFailedGeneric => '无法导入该笔记本。';

  @override
  String importFoundPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '要导入 $count 个页面。正在开始…',
    );
    return '$_temp0';
  }

  @override
  String importFoundSections(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '找到 $count 个分区。正在检查…',
    );
    return '$_temp0';
  }

  @override
  String get importLookingAround => '正在检查笔记本…';

  @override
  String importPartialBroke(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '出了点问题。已有 $count 个页面，Openote 稍后会完成其余部分。',
    );
    return '$_temp0';
  }

  @override
  String importPartialThrottled(String detail, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$detail 已有 $count 个页面。Openote 稍后会完成其余部分。',
    );
    return '$_temp0';
  }

  @override
  String get importReading => '正在读取笔记本…';

  @override
  String get importSigningIn => '正在登录 OneNote…';

  @override
  String importStoppedKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已停止。已导入 $count 个页面。你可以稍后继续完成。',
    );
    return '$_temp0';
  }

  @override
  String get importStopping => '正在停止…';

  @override
  String importThrottled(int seconds) {
    return 'Microsoft 要求 Openote 放慢速度。$seconds 秒后继续。';
  }

  @override
  String get importThrottledSoon => 'Microsoft 要求 Openote 放慢速度。即将继续。';

  @override
  String importWritingPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '正在导入 $count 页…',
    );
    return '$_temp0';
  }

  @override
  String importWritingSection(String name) {
    return '正在导入“$name”…';
  }

  @override
  String get insertBoard => '看板';

  @override
  String get insertBoardTip => '一列列可以拖动的卡片';

  @override
  String get insertCode => '代码';

  @override
  String get insertEquation => '公式';

  @override
  String get insertFile => '文件';

  @override
  String get insertFlashcardItem => '记忆卡';

  @override
  String get insertGroupImport => '导入';

  @override
  String get insertGroupLinkUp => '链接';

  @override
  String get insertGroupWrite => '书写';

  @override
  String get insertLinkToPage => '链接到页面';

  @override
  String get insertPageLink => '链接';

  @override
  String get insertPageWindow => '窗口';

  @override
  String get insertPdfAsCard => '在弹出的查看器中';

  @override
  String get insertPdfAsCardTip =>
      '在页面上放一个小按钮。点击它，即可在 Openote 自带的查看器中阅读 PDF，浮在笔记之上。';

  @override
  String get insertPdfFailed => '无法导入该 PDF。';

  @override
  String insertPdfImported(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已导入 $count 页',
    );
    return '$_temp0$where。可以用笔在上面书写，也可以搜索其中的文字。';
  }

  @override
  String get insertPdfOntoThisPage => '到本页';

  @override
  String get insertPdfPerPage => '每页单独一页';

  @override
  String get insertPdfPrintout => '作为讲义放在本页';

  @override
  String get insertPdfSlides => 'PDF';

  @override
  String get insertPdfUnreadable => '无法读取该 PDF。';

  @override
  String get insertPickImages => '图片';

  @override
  String get insertPickTables => '表格';

  @override
  String get insertPickVideo => '视频和音频';

  @override
  String get insertPicture => '图片';

  @override
  String get insertTable => '表格';

  @override
  String get insertTableFromFile => '来自文件';

  @override
  String get insertTableFromFileTip => 'CSV 或 Excel';

  @override
  String get insertVideo => '视频';

  @override
  String get insertVideoTip => '录像，或任意网页链接';

  @override
  String mathSemanticLabel(String latex) {
    return '公式：$latex';
  }

  @override
  String get navBinEmpty => '没有已删除的内容。';

  @override
  String navBinRetention(int days) {
    return '项目会在 $days 天后被彻底删除。';
  }

  @override
  String get navColour => '颜色';

  @override
  String get navComingUp => '即将到来';

  @override
  String navDeleteForeverTitle(String title) {
    return '彻底删除“$title”？';
  }

  @override
  String get navDeletePermanently => '彻底删除';

  @override
  String get navSectionsHeader => '分区';

  @override
  String get navNewSectionOrGroup => '新建分区或分区组';

  @override
  String get dropMoveAbove => '移到上方';

  @override
  String get dropMoveBelow => '移到下方';

  @override
  String get dropGroupTogether => '归为一组';

  @override
  String get dropMoveIntoGroup => '移入该组';

  @override
  String get dropMoveToSection => '移到分区';

  @override
  String get navBinEmptyAction => '清空';

  @override
  String get navBinEmptyTitle => '清空回收站？';

  @override
  String get navBinEmptyBody => '其中的所有内容都会被彻底删除。此操作无法撤销。';

  @override
  String get navBinEmptySharedNote => '云端文件夹中的笔记本只会从这台设备上移除。';

  @override
  String get navBinDeleteOneBody => '此操作无法撤销。';

  @override
  String get navBinKeepsCloudCopy => '它位于云端文件夹中，因此你的其他设备会保留各自的副本。';

  @override
  String get navBinDeleteNotebookBody => '其中的所有页面也会被删除。此操作无法撤销。';

  @override
  String get navBinKindPage => '页面';

  @override
  String get navBinKindSection => '分区';

  @override
  String get navBinKindGroup => '分组';

  @override
  String get navBinKindNotebook => '笔记本';

  @override
  String navBinItemLine(String kind, String when) {
    return '$kind · $when';
  }

  @override
  String get reviewTitle => '检查';

  @override
  String reviewChip(int count) {
    return '$count 项待检查';
  }

  @override
  String get reviewChecking => '正在检查…';

  @override
  String fixNoticeRevert(String word) {
    return '还原为“$word”';
  }

  @override
  String reviewSubtitle(int count, String language) {
    return '本页 · $count 项待检查 · $language';
  }

  @override
  String get reviewSpelling => '拼写';

  @override
  String get reviewGrammar => '语法';

  @override
  String get reviewPunctuation => '标点';

  @override
  String get reviewFixAll => '全部修正';

  @override
  String get reviewAccept => '接受';

  @override
  String get reviewIgnore => '忽略';

  @override
  String get reviewAddToDictionary => '添加到词典';

  @override
  String get reviewNotInDictionary => '不在词典中';

  @override
  String get reviewRemove => '移除';

  @override
  String get reviewAllClear => '没有需要检查的内容。';

  @override
  String reviewFixedSpelling(int count) {
    return '已修正 $count 处拼写错误。';
  }

  @override
  String reviewFixedGrammar(int count) {
    return '已修正 $count 处语法错误。';
  }

  @override
  String reviewFixedPunctuation(int count) {
    return '已修正 $count 处标点错误。';
  }

  @override
  String get navHideSections => '隐藏分区';

  @override
  String get navRecent => '最近';

  @override
  String get navFavourites => '收藏';

  @override
  String get navHomeEmpty => '打开过的页面会显示在这里。可在页面菜单中将页面加入收藏。';

  @override
  String get navRecentTip => '最近的页面和收藏';

  @override
  String get navLinkCopied => '链接已复制。';

  @override
  String navLockedCannotDelete(String title) {
    return '“$title”已锁定。请先移除密码。';
  }

  @override
  String get navMenuAddFavourite => '加入收藏';

  @override
  String get navMenuCopyLink => '复制链接';

  @override
  String get navMenuDuplicate => '制作副本';

  @override
  String get navMenuMakeSubpage => '设为子页面';

  @override
  String get navMenuMoveBackOut => '提升一级';

  @override
  String get navMenuMoveDown => '下移';

  @override
  String get navMenuMoveToGroup => '移动到分区组';

  @override
  String get navMenuMoveUp => '上移';

  @override
  String get navMenuNewPage => '新建页面';

  @override
  String get navMenuPrint => '打印';

  @override
  String get navMenuPrintSection => '打印分区';

  @override
  String get navMenuRemoveDeadline => '移除截止日期';

  @override
  String get navMenuRemoveFavourite => '取消收藏';

  @override
  String get navMenuRemovePasscode => '移除密码';

  @override
  String get navMenuRename => '重命名';

  @override
  String get navMenuSetDeadline => '设置截止日期';

  @override
  String get navMenuSortAZ => '按名称排序';

  @override
  String get navMenuSortEdited => '按最后修改时间排序';

  @override
  String navNewPageIn(String section) {
    return '在 $section 中新建页面';
  }

  @override
  String get navNewSection => '新建分区';

  @override
  String get navNewSectionGroup => '新建分组';

  @override
  String get navNoGroupTopLevel => '不分组';

  @override
  String navNoMatches(String query) {
    return '没有找到“$query”';
  }

  @override
  String get navNoPages => '还没有页面';

  @override
  String get navNoSections => '还没有分区';

  @override
  String get navOpen => '打开';

  @override
  String get navSeeAll => '查看全部';

  @override
  String navPasscodeRemoved(String title) {
    return '已移除“$title”的密码。';
  }

  @override
  String get navRecycleBin => '回收站';

  @override
  String get navRestore => '还原';

  @override
  String get navSearchHint => '搜索';

  @override
  String get navShowSections => '显示分区';

  @override
  String get navUndo => '撤销';

  @override
  String navMovedToBin(String title) {
    return '已将“$title”移至回收站。';
  }

  @override
  String get navUntitled => '无标题';

  @override
  String get defaultNotebookName => '我的笔记本';

  @override
  String defaultSectionName(int number) {
    return '分区 $number';
  }

  @override
  String defaultGroupName(int number) {
    return '分组 $number';
  }

  @override
  String get defaultPageName => '无标题页面';

  @override
  String defaultCopyName(String name) {
    return '$name 副本';
  }

  @override
  String nbCheckingPageProgress(int done, int total) {
    return '正在检查第 $done 页，共 $total 页…';
  }

  @override
  String get nbCheckingPages => '正在检查页面…';

  @override
  String get nbRemoveFromComputer => '从这台设备移除';

  @override
  String get nbDeleteEverywhere => '在所有位置删除';

  @override
  String nbDeleteEverywhereTitle(String title) {
    return '在所有位置删除“$title”？';
  }

  @override
  String get nbDeleteEverywhereBody => '它会从云盘文件夹和所有使用该文件夹的设备上删除。无法撤销。';

  @override
  String nbRemoveSharedTitle(String title) {
    return '从这台设备移除“$title”？';
  }

  @override
  String get nbCreate => '创建';

  @override
  String get nbDuplicate => '制作副本';

  @override
  String nbDuplicateGroup(int copies, String title, String size) {
    return '“$title” · $copies 份副本 · 可释放 $size';
  }

  @override
  String get nbDuplicates => '可能重复';

  @override
  String get nbDuplicatesHint => '它们名称和页数相同。请保留最大的那个，较小的可能是未完成的导入。';

  @override
  String get nbImportBusy => '已经有一个导入在进行 — 一次只能导入一个。';

  @override
  String get nbImportGit => 'git 地址';

  @override
  String get nbImportMarkdown => 'Markdown 文件夹';

  @override
  String get nbImportStarted => '正在后台导入 — 你可以继续做别的，完成后角落的卡片会提示。';

  @override
  String nbImportedFromOneNote(String what, String strokeNote) {
    return '已从 OneNote 导入 $what。$strokeNote';
  }

  @override
  String nbImportedPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已导入 $count 页',
    );
    return '$_temp0';
  }

  @override
  String nbImportedPagesProgress(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已导入 $count 页…',
    );
    return '$_temp0';
  }

  @override
  String get nbMoveToBin => '移到回收站';

  @override
  String get nbNameHint => '笔记本名称';

  @override
  String get nbNewTitle => '新建笔记本';

  @override
  String get nbNoMarkdown => '那个文件夹里没有找到 Markdown 文件。';

  @override
  String get nbNothingToRepair => '没有需要修复的内容。';

  @override
  String get nbOneFileEmpty => '没能从那个 .one 文件里读出任何内容。';

  @override
  String get nbOnePkgFileType => 'OneNote 笔记本包';

  @override
  String nbReadFileFailed(String reason) {
    return '无法读取该文件：$reason';
  }

  @override
  String nbReadFolderFailed(String reason) {
    return '无法导入该文件夹：$reason';
  }

  @override
  String get nbReadingFolder => '正在读取文件夹…';

  @override
  String get nbRename => '重命名';

  @override
  String nbRepairFailed(String reason) {
    return '修复失败：$reason';
  }

  @override
  String nbRepaired(String boxes, String pages) {
    return '已在 $pages 中修复 $boxes。';
  }

  @override
  String nbRepairedBoxes(int blocks) {
    String _temp0 = intl.Intl.pluralLogic(
      blocks,
      locale: localeName,
      other: '$blocks 个框',
    );
    return '$_temp0';
  }

  @override
  String nbRepairedPages(int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages 页',
    );
    return '$_temp0';
  }

  @override
  String get nbTitle => '笔记本';

  @override
  String get objectRowCharacters => '字符';

  @override
  String get objectRowCharactersNoSpaces => '不含空格';

  @override
  String get objectRowLandscape => '横向';

  @override
  String objectRowMinutes(int n) {
    return '$n 分钟';
  }

  @override
  String get objectRowPaperSize => '纸张大小';

  @override
  String get objectRowReadingTime => '阅读时间';

  @override
  String get objectRowSnapOff => '对齐网格：关';

  @override
  String get objectRowSnapOn => '对齐网格：开';

  @override
  String get objectRowWordCount => '字数统计';

  @override
  String objectRowWordTally(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted 字',
      zero: '暂无文字',
    );
    return '$_temp0';
  }

  @override
  String get objectRowWords => '字数';

  @override
  String get objectRowZoomFit => '缩放至合适大小';

  @override
  String objectRowZoomIn(String keys) {
    return '放大 ($keys)';
  }

  @override
  String objectRowZoomOut(String keys) {
    return '缩小 ($keys)';
  }

  @override
  String objectRowZoomPercent(int percent) {
    return '$percent%';
  }

  @override
  String objectRowZoomReset(String keys) {
    return '重置缩放 ($keys)';
  }

  @override
  String get onboardingCloudAction => '登录';

  @override
  String get onboardingCloudBody => '选择导出的文件，或登录 Microsoft。';

  @override
  String get onboardingCloudTitle => '从 OneNote 导入';

  @override
  String get onboardingFreshAction => '创建';

  @override
  String get onboardingFreshBody => '一个空白笔记本。你可以稍后导入笔记。';

  @override
  String get onboardingFreshTitle => '新建笔记本';

  @override
  String get onboardingImportDone => '你的笔记本准备好了';

  @override
  String get onboardingImportRunning => '请继续。角落里的卡片会在完成时提示。';

  @override
  String onboardingImportingFile(String fileName) {
    return '正在导入 $fileName';
  }

  @override
  String get onboardingNoNativeCore => '此版本的 Openote 无法导入 OneNote 文件。';

  @override
  String get onboardingOneNoteAction => '选择文件';

  @override
  String get onboardingOnePkgFileType => 'OneNote 笔记本包';

  @override
  String get onboardingOpenFailed => '无法打开那个笔记本。';

  @override
  String get onboardingReadFailed => '无法读取该文件。';

  @override
  String get onboardingStartWriting => '开始书写';

  @override
  String get onboardingStep1Body => '在任意位置点击并输入。拖动顶部栏移动框，也可以把图片拖进来。';

  @override
  String get onboardingStep1Title => '随处书写';

  @override
  String onboardingStep2Body(String keys) {
    return '按 $keys 插入公式，输入 1/2 会变成分数。在“绘图”选项卡中用笔、手指或鼠标绘图。';
  }

  @override
  String get onboardingStep2Title => '公式与手绘';

  @override
  String get onboardingStep3Body =>
      '每个笔记本都是一个开放格式的文件夹，无需账户。把它放进云盘文件夹，就能在其他设备上使用。';

  @override
  String get onboardingStep3Title => '笔记归你所有';

  @override
  String get onboardingSyncAction => '设置';

  @override
  String get onboardingSyncBodyAlso => '都不是？那就自己选一个文件夹。';

  @override
  String get onboardingSyncBodyFirst =>
      'Google Drive、OneDrive、iCloud、Dropbox、Syncthing 或 GitHub。';

  @override
  String get onboardingSyncTitle => '与另一台设备同步';

  @override
  String get oneNoteCloudContinue => '继续使用 Microsoft';

  @override
  String get oneNoteCloudEmpty => '此账户中没有笔记本。';

  @override
  String get oneNoteCloudLoading => '正在查找你的笔记本…';

  @override
  String get oneNoteCloudOther => '使用其他账户';

  @override
  String get oneNoteCloudSignIn => '登录 Microsoft';

  @override
  String get oneNoteCloudSigningIn => '正在等待浏览器…';

  @override
  String get oneNoteCloudTitle => '从 OneNote 导入';

  @override
  String get oneNoteFileBody => '无需登录。请先在 Windows 版 OneNote 中导出笔记本或分区。';

  @override
  String get oneNoteFileTitle => '使用导出的文件';

  @override
  String get oneNotePickTitle => '选择哪些笔记本？';

  @override
  String get oneNoteSignInBody => '适用于个人 Microsoft 账户。';

  @override
  String get penButtonEraser => '橡皮擦';

  @override
  String get penButtonLasso => '套索';

  @override
  String get penButtonNothing => '无';

  @override
  String get penButtonSelect => '选择';

  @override
  String get settingsAbout => '关于';

  @override
  String get settingsAi => 'AI 访问';

  @override
  String get settingsAiOff => '关闭。连接 Claude 或其他 AI 助手。';

  @override
  String get settingsAiOn => '开启。此设备上的 AI 助手可以读取你的笔记。';

  @override
  String get settingsAppearance => '外观';

  @override
  String get settingsCheckUpdates => '检查更新';

  @override
  String get settingsConnections => '连接';

  @override
  String get settingsDiagnostics => '诊断';

  @override
  String get settingsHelp => '帮助';

  @override
  String get settingsUiScale => '界面大小';

  @override
  String get settingsUiScaleHint => '放大或缩小整个窗口。';

  @override
  String settingsUiScaleLimited(String size) {
    return '当前显示为 $size：此窗口太小，无法再放大。';
  }

  @override
  String get settingsLanguage => '语言';

  @override
  String get settingsLanguageAuto => '系统默认';

  @override
  String get settingsLanguageContribute => '如何添加或修正一种语言';

  @override
  String get settingsPenAndTouch => '触控笔与触摸';

  @override
  String get settingsPenButton => '触控笔侧键';

  @override
  String get settingsPenButtonHint => '按住时使用的工具。';

  @override
  String get settingsHoldToErase => '停住即擦除';

  @override
  String get settingsHoldToEraseHint => '抬起触控笔前一直擦除。';

  @override
  String get settingsScribbleToErase => '涂抹即擦除';

  @override
  String get settingsScribbleToEraseHint => '在笔迹上来回涂抹即可擦除。';

  @override
  String get settingsPenTest => '触控笔与触摸测试';

  @override
  String get settingsPenTestHint => '你的触控笔及其按键汇报的内容。';

  @override
  String get settingsShortcuts => '键盘快捷键';

  @override
  String get settingsReportProblem => '报告问题或提出想法';

  @override
  String get settingsReportProblemHint => '打开 GitHub，需要一个免费的 GitHub 账号。';

  @override
  String get settingsContact => '联系我们';

  @override
  String get settingsContactHint => '发邮件至 info@openote.org，会打开你的邮件应用。';

  @override
  String get settingsSpellCheck => '拼写检查';

  @override
  String get appearanceNightInk => '夜墨';

  @override
  String get appearanceMidnight => '午夜';

  @override
  String get appearanceHighContrast => '高对比度';

  @override
  String get settingsMatchComputer => '跟随我的设备';

  @override
  String get settingsMatchComputerHint => '浅色或深色，与设备一致。';

  @override
  String get settingsWhenLight => '设备为浅色时';

  @override
  String get settingsWhenDark => '设备为深色时';

  @override
  String get settingsThemeGallery => '主题';

  @override
  String settingsThemeFollowingLight(String name) {
    return '你的设备现在是浅色，因此 Openote 显示“$name”。';
  }

  @override
  String settingsThemeFollowingDark(String name) {
    return '你的设备现在是深色，因此 Openote 显示“$name”。';
  }

  @override
  String get settingsFestive => '节日装饰';

  @override
  String get settingsThemeDark => '深色';

  @override
  String get settingsThemeLight => '浅色';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsTouchDrawing => '用手指绘图';

  @override
  String get settingsTouchDrawingHint => '双指始终用于平移和缩放。';

  @override
  String settingsUpToDate(String version) {
    return '已是最新版本（$version）。';
  }

  @override
  String settingsVersion(String version) {
    return 'Openote $version';
  }

  @override
  String get settingsWelcomeTour => '新手导览';

  @override
  String get settingsWelcomeTourHint => 'Openote 简短导览。';

  @override
  String get settingsWhatsNew => '更新内容';

  @override
  String get settingsWriting => '书写与绘图';

  @override
  String get shellAlreadyUpToDate => '已是最新。';

  @override
  String shellCloseEsc(String keys) {
    return '关闭 ($keys)';
  }

  @override
  String get shellCreateFirstPage => '新建页面';

  @override
  String get shellDemoNothingSaved => '演示版。不会保存任何内容。';

  @override
  String get shellEmptyBody => '你在这里做的一切都留在自己的设备上，\n用的是属于你自己的开放格式。';

  @override
  String get shellEmptyTitle => '还没有页面';

  @override
  String get shellHeadingsHint => '在行首输入 # 即可创建标题。';

  @override
  String get shellLinkedFrom => '被链接自';

  @override
  String get shellLinksTo => '链接到';

  @override
  String shellNextMatch(String keys) {
    return '下一个匹配 ($keys)';
  }

  @override
  String get shellNoBacklinks => '还没有页面链接到这里。';

  @override
  String get shellNoHeadings => '本页没有标题。';

  @override
  String get shellNoLinks => '这个页面还没有链接到任何地方。';

  @override
  String get shellNoMatches => '没有匹配项';

  @override
  String get shellNoTags => '这个笔记本里还没有标记。';

  @override
  String get shellNothingReplaced => '没有替换任何内容。';

  @override
  String shellPreviousMatch(String keys) {
    return '上一个匹配 ($keys)';
  }

  @override
  String shellPulled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已收到 $count 处改动。',
    );
    return '$_temp0';
  }

  @override
  String get shellReplace => '替换';

  @override
  String get shellReplaceAll => '全部替换';

  @override
  String get shellReplaceWith => '替换为';

  @override
  String shellReplaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已替换 $count 处。',
    );
    return '$_temp0';
  }

  @override
  String get shellChangesSaved => '更改已保存';

  @override
  String get shellSaving => '正在保存…';

  @override
  String shellTagGroup(String tag, int count) {
    return '$tag（$count）';
  }

  @override
  String get shellTagsHint => '标记一行，方便再次找到、复习或设置到期日。';

  @override
  String get shellUnlock => '解锁';

  @override
  String get tableColumnLeft => '在左侧插入列';

  @override
  String get tableColumnRight => '在右侧插入列';

  @override
  String get tableDeleteColumn => '删除列';

  @override
  String get tableDeleteRow => '删除行';

  @override
  String get tableRowAbove => '在上方插入行';

  @override
  String get tableRowBelow => '在下方插入行';

  @override
  String get tagContact => '联系人';

  @override
  String get tagCritical => '紧急';

  @override
  String get tagCustom => '标记';

  @override
  String get tagDefinition => '定义';

  @override
  String get tagIdea => '想法';

  @override
  String get tagImportant => '重要';

  @override
  String get tagQuestion => '问题';

  @override
  String get tagRemember => '记住';

  @override
  String get tagTodo => '待办';

  @override
  String get touchDrawAlways => '总是';

  @override
  String get touchDrawAuto => '自动';

  @override
  String get touchDrawNever => '从不';

  @override
  String updateAvailable(String version) {
    return 'Openote $version 已发布';
  }

  @override
  String updateYouHave(String version) {
    return '你当前的版本是 $version。';
  }

  @override
  String get updateDownloading => '正在下载…';

  @override
  String updateDownloadingPercent(int percent) {
    return '正在下载… $percent%';
  }

  @override
  String get updateWillRestart => '会先保存你的笔记。然后 Openote 关闭、更新并重新打开。';

  @override
  String get updateInstallYourself => '请自行下载并安装。';

  @override
  String get updateNotNow => '暂不更新';

  @override
  String get updateNow => '立即更新';

  @override
  String get updateDownload => '前往下载';

  @override
  String get settingsGrammarCheck => '检查语法';

  @override
  String get settingsAutoCorrect => '修正小的拼写错误';

  @override
  String get settingsAutoCapitalize => '句首自动大写';

  @override
  String get settingsSpellLanguage => '拼写检查语言';

  @override
  String get settingsSpellLanguageSystem => '系统默认';

  @override
  String get settingsSpellLanguageOther => '其他语言（不检查）';

  @override
  String get settingsEnglishAU => '英语（澳大利亚）';

  @override
  String get settingsEnglishGB => '英语（英国）';

  @override
  String get settingsEnglishUS => '英语（美国）';

  @override
  String get settingsEnglishCA => '英语（加拿大）';

  @override
  String get settingsEnglishIN => '英语（印度）';

  @override
  String get settingsWritingEnglishOnly => '语法、拼写修正和大写仅适用于英语。';

  @override
  String get barTabWrite => '书写';

  @override
  String get insertNotYet => '暂不支持';

  @override
  String get barHideKeyboard => '收起键盘';

  @override
  String get pageSheetBlank => '空白';

  @override
  String get pageSheetGrid => '方格';

  @override
  String get pageSheetDots => '点阵';

  @override
  String get pageSheetRuled => '横线';

  @override
  String get pageSheetPaper => '纸张';

  @override
  String get pageSheetCanvas => '画布';

  @override
  String get pageSheetSnap => '吸附';

  @override
  String get pageSheetFit => '适应';

  @override
  String get navOpening => '正在打开笔记本…';

  @override
  String get openFolderTitle => '从文件夹打开';

  @override
  String get openFolderBody =>
      '请选择存放笔记本的文件夹，例如 Google Drive、OneDrive 或 Dropbox 中的文件夹。';

  @override
  String get openFolderChoose => '选择文件夹';

  @override
  String get openFolderNone =>
      '那里没有笔记本。请选择包含它们的文件夹，或某个笔记本自己的文件夹（以 .onotebook 结尾）。';

  @override
  String get openFolderLooking => '正在查找笔记本…';

  @override
  String get openFolderReading => '正在读取笔记…';

  @override
  String get openFolderOpened => '已打开。图片会在浏览到时加载。';

  @override
  String get openFolderUnreadable => '无法读取该文件夹。请重新选择并允许访问。';

  @override
  String get openFolderNotNotebook => '该文件夹不是笔记本。请选择以 .onotebook 结尾的文件夹。';

  @override
  String openFolderReadFailed(String reason) {
    return '无法读取该笔记本。$reason';
  }

  @override
  String get openNoticeNotFound => '找不到笔记本';

  @override
  String get openNoticeNotNotebook => '不是笔记本';

  @override
  String get openNoticeAdded => '已添加笔记本';

  @override
  String get openNoticeFailed => '无法打开笔记本';

  @override
  String get openNoticeUntouched => '你的其他笔记本没有变化。';

  @override
  String openMissing(String title) {
    return '无法打开“$title”，因为找不到它的工作文件。如果它在移动硬盘或 U 盘上，请接入后重试。你的笔记安全地保存在笔记本文件夹中。';
  }

  @override
  String openBusy(String title) {
    return '无法打开“$title”。可能有其他程序正在使用它，或者磁盘已满。你的笔记是安全的。请稍后重试。';
  }

  @override
  String get openGone => '它可能已被移动、重命名或删除。';

  @override
  String get openUnreadable => '无法读取该文件。可能有其他程序正在使用它，或者你没有权限。';

  @override
  String get openNotNotebook => '该文件不是 Openote 笔记本。';

  @override
  String get openWorkingFile => '这是工作文件，不是笔记本。请改为打开笔记本文件夹。';

  @override
  String openCopied(String title) {
    return '“$title”的副本现已加入你的笔记本。你的更改会保存到副本，而不是你打开的文件。';
  }

  @override
  String openAlready(String title) {
    return '“$title”已经打开。';
  }

  @override
  String openDone(String title) {
    return '已打开“$title”。';
  }

  @override
  String notebookPointerNote(String title) {
    return 'Openote 笔记本：“$title”\n\n双击此文件即可打开。\n\n整个文件夹就是这个笔记本，请不要拆分其中的文件。要在其他设备上使用，请把它放在云盘文件夹中。';
  }

  @override
  String get openFolderAndroidHint =>
      '请选择存放笔记本的文件夹。在 Google Drive 中通常是“Openote”。然后点按“使用此文件夹”。';

  @override
  String get openFolderFound => '找到的笔记本';

  @override
  String protectLockTitle(String title) {
    return '锁定“$title”';
  }

  @override
  String protectLockedTitle(String title) {
    return '“$title”已锁定';
  }

  @override
  String get protectReadHint => '输入密码即可阅读。';

  @override
  String get protectBetaHeadline => '测试版：锁定只会隐藏页面，还不会加密。';

  @override
  String get protectBetaBody => '能打开笔记本文件的人仍然可以读到它。忘记的密码无法找回。';

  @override
  String get protectPasscode => '密码';

  @override
  String get protectPasscodeAgain => '再次输入密码';

  @override
  String get protectAskAgain => '再次询问';

  @override
  String get protectLock => '锁定';

  @override
  String get protectEnterPasscode => '请输入密码。';

  @override
  String get protectMismatch => '两次输入的密码不一致。';

  @override
  String get protectWrong => '密码错误。';

  @override
  String get protectPolicyAlways => '每次';

  @override
  String get protectPolicyTenMinutes => '10 分钟后';

  @override
  String get protectPolicyOneHour => '1 小时后';

  @override
  String get protectPolicySession => 'Openote 重启后';

  @override
  String get linkTitleNew => '链接';

  @override
  String get linkTitleEdit => '编辑链接';

  @override
  String get linkTextToShow => '显示的文字';

  @override
  String get linkNothingSelected => '没有选中任何内容。';

  @override
  String get linkAddress => '地址';

  @override
  String get linkOrPage => '或链接到某个页面';

  @override
  String get linkRemove => '移除链接';

  @override
  String get linkUpdate => '更新';

  @override
  String get linkInsert => '插入';

  @override
  String get linkNeedWords => '请为链接填写要显示的文字。';

  @override
  String get linkBadAddress => 'Openote 无法打开这个地址。试试类似 https://example.com 的地址。';

  @override
  String get linkNoCaret => '请先点击要放链接的位置。';

  @override
  String get linkOneLine => '请选择同一行中的文字。';

  @override
  String get linkOnObject => '链接只能加在文字上，不能加在图片、表格或记忆卡上。';

  @override
  String get linkOnMaths => '链接不能加在公式上。';

  @override
  String get linkBrackets => '请选择不含方括号的文字。';

  @override
  String get linkNested => '请选择无格式的文字，或点进链接里编辑它。';

  @override
  String fileLinkTitle(String name) {
    return '打开“$name”？';
  }

  @override
  String fileLinkFrom(String folder) {
    return '位于此设备的 $folder';
  }

  @override
  String fileLinkMissing(String name) {
    return '此设备上没有“$name”。';
  }

  @override
  String get fileLinkRuns => '链接不能打开程序或脚本。';

  @override
  String get fileLinkNetwork => '请选择此设备上的内容，而不是网络上的。';

  @override
  String get settingsKeepRunning => '关闭窗口后继续运行';

  @override
  String get settingsKeepRunningHint => '同步和提醒会继续。';

  @override
  String get backgroundTitle => 'Openote 仍在同步';

  @override
  String get backgroundBody => '它会在后台保持打开，让你的笔记和提醒继续工作。';

  @override
  String get backgroundCloseCompletely => '完全关闭';

  @override
  String get backgroundQuit => '退出';

  @override
  String get alertsTitle => '事件提醒';

  @override
  String get alertsIntro => 'Openote 可以在事件开始前提醒你。选择要提醒的类型。它会根据事件名称判断类型。';

  @override
  String get alertsPreset => '日程开始前 10 分钟提醒我';

  @override
  String get alertsAllOff => '全部关闭';

  @override
  String get alertsWhileRunning => '只有 Openote 打开时才会显示提醒。错过的会在这里等你。';

  @override
  String get alertsAtStart => '开始时';

  @override
  String alertsMinutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String get eventKindLecture => '讲座课';

  @override
  String get eventKindTutorial => '辅导课';

  @override
  String get eventKindLab => '实验 / 实践';

  @override
  String get eventKindWorkshop => '研讨工作坊';

  @override
  String get eventKindSeminar => '研讨课';

  @override
  String get eventKindExam => '考试 / 测验';

  @override
  String get eventKindMeeting => '会议';

  @override
  String get eventKindOther => '其他';

  @override
  String get commonOk => '确定';

  @override
  String get saveProblemNotAddedShort => '无法添加';

  @override
  String get saveProblemNotAdded =>
      '无法保存这张图片或这个文件，所以它不在你的笔记本里。请检查磁盘是否已满或为只读，然后重新添加。';

  @override
  String get saveProblemNotOnDriveShort => '尚未发送到 Drive';

  @override
  String get saveProblemNotRecordedShort => '已保存，但未同步';

  @override
  String get saveProblemNotRecorded =>
      '你的笔记已保存，但其他设备和备份可能会落后。没有丢失任何内容。\n\n请检查磁盘是否已满或为只读，以及你的云应用是否已处理完毕。每次保存时 Openote 都会重试。';

  @override
  String get saveProblemPageShort => '无法保存此页面';

  @override
  String get saveProblemPage =>
      '你的更改仍在屏幕上。请检查磁盘是否已满，以及是否有其他程序打开了这个笔记本。你输入时 Openote 会重试。\n\n如果你关闭 Openote，它会先保持打开一次。再次关闭，这些更改就会丢失。';

  @override
  String get saveProblemPicturesShort => '部分图片可能丢失';

  @override
  String saveProblemPictures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '这台设备上找不到 $count 张图片或绘图，所以它们显示为空白。如果其他设备同步了它们，或者你重新添加，它们就会恢复。\n\n请检查磁盘是否已满或为只读，然后重新打开笔记本。',
    );
    return '$_temp0';
  }

  @override
  String get saveProblemListLockedShort => '笔记本列表为只读';

  @override
  String get saveProblemNewerShort => '只读。请更新 Openote';

  @override
  String get saveProblemNewer =>
      '较新的 Openote 更改过这个笔记本。你的笔记是安全的，但你现在输入的内容不会被保留。\n\n请更新 Openote 后再编辑。';

  @override
  String get saveProblemListShort => '无法保存你的笔记本列表';

  @override
  String get saveProblemList => '你的笔记本列表和设置未保存。请检查磁盘。如果你关闭 Openote，它会先保持打开一次。';

  @override
  String get mcpTitle => 'AI 访问';

  @override
  String get mcpIntro =>
      '让 Claude 等 AI 助手阅读和搜索你的笔记、给你出题并制作记忆卡。仅在此设备上、Openote 打开时有效。撤销可还原它添加的任何内容。';

  @override
  String get mcpPasscodeNote =>
      'AI 助手无法查看或更改任何设有密码的内容，即使已解锁也一样。能打开你设备上文件的工具仍可能读取它。';

  @override
  String get mcpCouldNotStart => '无法启动 AI 访问。';

  @override
  String mcpReady(String lastUsed) {
    return '已就绪。$lastUsed';
  }

  @override
  String get mcpNeverUsed => '自 Openote 打开以来还没有 AI 助手使用过。';

  @override
  String get mcpUsedJustNow => '刚刚被 AI 助手使用过。';

  @override
  String mcpUsedMinutesAgo(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes 分钟前被 AI 助手使用过。',
    );
    return '$_temp0';
  }

  @override
  String mcpUsedHoursAgo(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours 小时前被 AI 助手使用过。',
    );
    return '$_temp0';
  }

  @override
  String get mcpUsedOverADay => '一天多以前被 AI 助手使用过。';

  @override
  String get mcpRestartHint => '如果你的 AI 助手已经打开，请重新启动它。';

  @override
  String mcpClientIsSetUp(String name) {
    return '$name 已设置';
  }

  @override
  String mcpSetUpClient(String name) {
    return '设置 $name';
  }

  @override
  String get mcpClaudeApp => 'Claude 应用';

  @override
  String get mcpChatGptApp => 'ChatGPT 应用';

  @override
  String get mcpWebsiteNote =>
      'ChatGPT 和 Gemini 网站无法连接，因为它们访问不到你的设备。请使用它们的应用或命令行工具。';

  @override
  String get mcpCopyAddress => '复制地址';

  @override
  String get mcpCopyConfiguration => '复制配置';

  @override
  String get mcpOtherTools => '其他 AI 工具（高级）';

  @override
  String get mcpOtherToolsBody => '任何支持 MCP 的工具都可以连接。密钥就是密码，只粘贴到你信任的工具中。';

  @override
  String mcpListening(String port) {
    return '正在监听端口 $port，仅限这台设备。';
  }

  @override
  String get mcpNotListening => '未在监听。';

  @override
  String get mcpCliIntro => '命令行工具请运行一次：';

  @override
  String get mcpCopyCommand => '复制命令';

  @override
  String get mcpCopied => '已复制。其中包含密码，只粘贴到你自己的工具中。';

  @override
  String get mcpChatGptUnparsable => 'ChatGPT 的设置文件未作更改。请复制“高级”中的配置并自行添加。';

  @override
  String get mcpSaveFailed => '无法保存连接。';

  @override
  String get mcpChatGptSetUp => '已设置。请重新启动 ChatGPT 应用。';

  @override
  String get mcpChatGptSavedOnly => '已保存。安装 ChatGPT 应用或 Codex 后即可连接。';

  @override
  String mcpClientUnreadable(String name) {
    return '无法读取 $name 的设置文件，因此未作更改。请使用“高级”中的信息。';
  }

  @override
  String mcpClientSetUp(String name) {
    return '已设置。如果 $name 已打开，请重新启动，然后试试“就我这周写的内容考考我”。';
  }

  @override
  String mcpClientNotInstalled(String name) {
    return '似乎没有安装 $name。安装后即可连接。';
  }

  @override
  String get timeNow => '现在';

  @override
  String timeMinutesShort(String n) {
    return '$n 分钟';
  }

  @override
  String timeHoursShort(String n) {
    return '$n 小时';
  }

  @override
  String timeDaysShort(String n) {
    return '$n 天';
  }

  @override
  String timeMonthsShort(String n) {
    return '$n 个月';
  }

  @override
  String timeYearsShort(String n) {
    return '$n 年';
  }

  @override
  String get countdownToday => '今天';

  @override
  String get countdownTomorrow => '明天';

  @override
  String get countdownYesterday => '昨天';

  @override
  String countdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天',
    );
    return '$_temp0';
  }

  @override
  String countdownDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天前',
    );
    return '$_temp0';
  }

  @override
  String get countdownPassed => '已过';

  @override
  String get monthsShort => '1月,2月,3月,4月,5月,6月,7月,8月,9月,10月,11月,12月';

  @override
  String dateDayMonth(String day, String month) {
    return '$month$day日';
  }

  @override
  String dateDayMonthYear(String day, String month, String year) {
    return '$year年$month$day日';
  }

  @override
  String get gradeAgain => '重来';

  @override
  String get gradeHard => '困难';

  @override
  String get gradeGood => '良好';

  @override
  String get gradeEasy => '简单';

  @override
  String get deckThisPage => '本页';

  @override
  String get deckThisSection => '本分区';

  @override
  String get deckWholeNotebook => '整个笔记本';

  @override
  String get studyAnkiText => 'Anki 文本';

  @override
  String studyExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已导出 $count 张记忆卡。在 Anki 中选择“文件 ▸ 导入”。',
    );
    return '$_temp0';
  }

  @override
  String get studyForgetTitle => '要重置复习计划吗？';

  @override
  String studyForgetBody(String scope) {
    String _temp0 = intl.Intl.selectLogic(
      scope,
      {
        'page': '本页的所有记忆卡都会重新变成新卡。你的笔记不会改变。',
        'section': '本分区的所有记忆卡都会重新变成新卡。你的笔记不会改变。',
        'other': '整个笔记本的所有记忆卡都会重新变成新卡。你的笔记不会改变。',
      },
    );
    return '$_temp0';
  }

  @override
  String get studyForget => '重置';

  @override
  String studyResetCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已重置 $count 张记忆卡。',
    );
    return '$_temp0';
  }

  @override
  String get studyEnd => '结束';

  @override
  String get studyDeckActions => '更多';

  @override
  String get studyExportAnki => '导出到 Anki';

  @override
  String get studySetDeadline => '设置截止日期';

  @override
  String get studyChangeDeadline => '修改截止日期';

  @override
  String get studyRemoveDeadline => '移除截止日期';

  @override
  String get studyForgetSchedule => '重置复习计划';

  @override
  String get studyDue => '张待复习';

  @override
  String studyCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 张记忆卡',
    );
    return '$_temp0';
  }

  @override
  String studyNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 张新卡',
    );
    return '$_temp0';
  }

  @override
  String get studyReview => '回顾';

  @override
  String get studyAllCaughtUp => '全部完成。';

  @override
  String studyAllCaughtUpNext(String delay) {
    return '全部完成。下一张记忆卡 $delay后到期。';
  }

  @override
  String get studyPracticeAll => '全部练习';

  @override
  String get studyPracticeNote => '练习不会改变你的复习计划。';

  @override
  String get studyThisSection => '回顾这个分区';

  @override
  String studyDeadlineWhen(String when) {
    return '截止 $when';
  }

  @override
  String get studyKeepSchedule => '这些记忆卡保持原有的复习计划。';

  @override
  String get studyDeadlineGoodLuck => '所有记忆卡都看过了。祝你好运。';

  @override
  String studyDeadlineUnseenToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '还有 $count 张没看过。',
    );
    return '$_temp0';
  }

  @override
  String studyAllSeen(String count) {
    return '$count 张都看过了。继续加油。';
  }

  @override
  String studyToLearn(String count, String perDay) {
    return '还要学 $count 张。每天 $perDay 张就能学完。';
  }

  @override
  String get studyDeadlineToday => '今天截止';

  @override
  String get studySeen => '已看过';

  @override
  String studyNOfM(String n, String total) {
    return '$n / $total';
  }

  @override
  String get studyAddDeadline => '添加截止日期';

  @override
  String studyReviewedToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '今天复习了 $count 张',
    );
    return '$_temp0';
  }

  @override
  String get studyNothingToday => '今天还没有复习';

  @override
  String studyStreakAtRisk(String days) {
    return '连续 $days 天。今天回顾就能保持。';
  }

  @override
  String studyStreak(String days, String today) {
    return '连续 $days 天 · 今天 $today 张';
  }

  @override
  String studyActivityTip(String days) {
    return '最近 $days 天回顾的记忆卡';
  }

  @override
  String get studyDeck => '卡组';

  @override
  String get studyNoCards => '还没有记忆卡。';

  @override
  String get studyRecipeQuestion => '把一行标记为“问题”。在下面缩进写答案。';

  @override
  String get studyRecipeDefinition => '把一行标记为“定义”，写成“术语 — 含义”。';

  @override
  String get studyRecipeCloze => '或者高亮已标记行中的一部分，把它变成填空。';

  @override
  String get studyCardsAreNotes => '修改笔记，它的记忆卡也会随之改变。';

  @override
  String studyReviewedCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '回顾了 $count 张记忆卡。',
    );
    return '$_temp0';
  }

  @override
  String studyStillDue(String count) {
    return '这个卡组还有 $count 张待复习。';
  }

  @override
  String get studyNothingElseDue => '没有其他待复习的了。';

  @override
  String studyNextCardIn(String delay) {
    return '下一张记忆卡 $delay后到期。';
  }

  @override
  String studyNeedAnotherLook(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 张需要再看一遍。',
    );
    return '$_temp0';
  }

  @override
  String get studyDeadlineTodayDot => '今天截止。';

  @override
  String studyUntilDeadline(String countdown) {
    return '距离截止：$countdown。';
  }

  @override
  String studyUntilDeadlineUnseen(String countdown, String count) {
    return '距离截止：$countdown · 还有 $count 张没看过。';
  }

  @override
  String studyReviewAgain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '再回顾这些',
    );
    return '$_temp0';
  }

  @override
  String get studyKeepGoing => '继续';

  @override
  String get studyPracticeBadge => '练习';

  @override
  String get studyShowAnswer => '显示答案';

  @override
  String get studyOpenNote => '打开笔记';

  @override
  String get studyAnswerHidden => '答案已隐藏';

  @override
  String get studyAnswer => '答案';

  @override
  String get cardQuestion => '问题';

  @override
  String get cardAnswer => '答案';

  @override
  String get cardNoQuestion => '还没有问题';

  @override
  String get cardNoAnswer => '还没有答案';

  @override
  String get cardTypeQuestion => '输入问题';

  @override
  String get cardTypeAnswer => '输入答案';

  @override
  String get cardEditSide => '编辑这一面';

  @override
  String get studyFillBlank => '填空';

  @override
  String studyDeadlineMenu(String when, String countdown) {
    return '截止 $when · $countdown';
  }

  @override
  String get deadlineTitle => '截止日期';

  @override
  String deadlineTitleFor(String section) {
    return '截止：$section';
  }

  @override
  String deadlineRemoved(String date) {
    return '已移除截止日期（$date）。';
  }

  @override
  String get examUseDate => '使用这个日期';

  @override
  String get examWhatTime => '几点开始？';

  @override
  String get examDate => '日期';

  @override
  String get examAddTime => '添加开始时间';

  @override
  String get examStarts => '开始';

  @override
  String get examNoTime => '不设时间';

  @override
  String get examTimeOptional => '可选。';

  @override
  String get examShownOnDay => '当天显示。';

  @override
  String get examSet => '设置';

  @override
  String get weekdaysShort => '周一,周二,周三,周四,周五,周六,周日';

  @override
  String get weekdayInitials => '一,二,三,四,五,六,日';

  @override
  String dateDayFull(String weekday, String day, String month) {
    return '$month$day日 $weekday';
  }

  @override
  String planMonthYear(String month, String year) {
    return '$year年$month';
  }

  @override
  String whenInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天后',
    );
    return '$_temp0';
  }

  @override
  String get agendaOverdue => '已逾期';

  @override
  String get agendaToday => '今天';

  @override
  String get agendaTomorrow => '明天';

  @override
  String get agendaThisWeek => '本周';

  @override
  String get agendaLater => '以后';

  @override
  String get agendaDone => '已完成';

  @override
  String get planShowList => '显示列表';

  @override
  String get planShowMonth => '显示月份';

  @override
  String planRemindersAway(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '你离开期间有 $count 条提醒',
    );
    return '$_temp0';
  }

  @override
  String planRemindersHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条提醒',
      one: '1 条提醒',
    );
    return '$_temp0';
  }

  @override
  String get planDoneAll => '全部标为完成';

  @override
  String planTimetableError(String error) {
    return '无法更新日历，因此显示上一份副本。$error';
  }

  @override
  String planCalendarNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个日历问题',
    );
    return '$_temp0';
  }

  @override
  String get planShowAll => '显示全部';

  @override
  String get planNothingOnDay => '这一天没有安排。';

  @override
  String get planDoneReminder => '标为完成';

  @override
  String get planEmptyHeadline => '还没有带日期的内容。';

  @override
  String get planEmptyBody => '截止日期、提醒和日历事件都显示在这里。';

  @override
  String get planAddReminder => '添加提醒';

  @override
  String get planSubscribe => '添加日历';

  @override
  String get planAddDate => '添加日期';

  @override
  String get planMenuReminder => '提醒';

  @override
  String get planMenuDeadline => '截止日期';

  @override
  String get planMenuTask => '本页的到期日';

  @override
  String get planSettings => '计划设置';

  @override
  String get planChangeTimetable => '更换日历';

  @override
  String get planRemoveTimetable => '移除日历';

  @override
  String get planTimetable => '日历';

  @override
  String planRefreshError(String name, String error) {
    return '$name：$error。刷新';
  }

  @override
  String planRefresh(String name) {
    return '刷新 $name';
  }

  @override
  String planRefreshUpdated(String name, String when) {
    return '刷新 $name（$when更新）';
  }

  @override
  String get planMoveToday => '移到今天';

  @override
  String get planMoveTomorrow => '移到明天';

  @override
  String get planMoveWeek => '推迟一周';

  @override
  String get planDeleteReminder => '删除提醒';

  @override
  String get planClearDate => '清除日期';

  @override
  String get planReadOnly => '来自你的日历。只读。';

  @override
  String get planWhichSection => '哪个分区？';

  @override
  String get planTagFirst => '请先标记本页的一行。';

  @override
  String get planWhichLine => '哪一行设置到期日？';

  @override
  String get planEmptyLine => '空行';

  @override
  String get planDueDate => '到期日';

  @override
  String planReminderSet(String time, String when) {
    return '已设置 $when $time 的提醒。';
  }

  @override
  String get planTimetableAdded => '已添加日历。';

  @override
  String planCouldNotLoad(String error) {
    return '无法加载该日历。$error';
  }

  @override
  String get planAboutCalendar => '日历问题';

  @override
  String get planAboutCalendarBody => '这些部分无法准确读取。时间以此设备的时区显示。';

  @override
  String get planPickDate => '选择日期';

  @override
  String get planSnooze => '稍后提醒';

  @override
  String get planSnooze10 => '10 分钟';

  @override
  String get planSnoozeHour => '1 小时';

  @override
  String get planSnooze3Hours => '3 小时';

  @override
  String get planSnoozeTomorrow => '明天';

  @override
  String get planRemindMe => '提醒我';

  @override
  String get planReminderHint => '回头看 2.7 的证明';

  @override
  String get planIn30 => '30 分钟后';

  @override
  String get planInHour => '1 小时后';

  @override
  String get planThisEvening => '今晚';

  @override
  String get planTomorrowMorning => '明天早上';

  @override
  String get planNudgeNote => 'Openote 打开时会显示提醒。错过的提醒会等你。';

  @override
  String get planSubscribeBody =>
      '粘贴你日历的私密地址，可来自 Google 日历、Outlook、Apple 日历或其他日历。通常以 .ics 结尾。无需登录。';

  @override
  String get planReadOnlyNote => 'Openote 只读取你的日历，从不更改它。';

  @override
  String get planSubscribeButton => '添加';

  @override
  String get planNow => '现在';

  @override
  String get planNext => '接下来';

  @override
  String get planThen => '然后';

  @override
  String get planUntitledEvent => '无标题事件';

  @override
  String planJoin(String provider) {
    return '加入 $provider';
  }

  @override
  String planInMinutes(String minutes) {
    return '$minutes 分钟后';
  }

  @override
  String planAtTime(String time) {
    return '$time';
  }

  @override
  String planUntil(String time) {
    return '到 $time';
  }

  @override
  String planCouldNotOpenLink(String url) {
    return '无法打开该链接：$url';
  }

  @override
  String get planPrevMonth => '上个月';

  @override
  String get planNextMonth => '下个月';

  @override
  String alertWaiting(String count) {
    return '$count 条待处理';
  }

  @override
  String alertWaitingMore(String count, String hidden) {
    return '$count 条待处理 · 下面还有 $hidden 条';
  }

  @override
  String alertWhileAway(String count) {
    return '你离开期间有 $count 条';
  }

  @override
  String get alertDismissAll => '全部关闭';

  @override
  String get alertDismiss => '关闭';

  @override
  String get alertStartingNow => '正在开始';

  @override
  String alertInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 分钟后',
    );
    return '$_temp0';
  }

  @override
  String alertWasDue(String time) {
    return '原定于 $time';
  }

  @override
  String get runWarningTitle => '运行这段代码？';

  @override
  String get runWarningBody => '代码在你的设备上运行，Openote 无法完全隔离它。只运行你信任的代码。';

  @override
  String get runWarningRun => '运行';

  @override
  String get runWarningDontRun => '不运行';

  @override
  String get runWarningDontShow => '不再显示';

  @override
  String get studyGettingReady => '正在准备记忆卡…';

  @override
  String get studyGettingReadyNote => '只需一次，片刻即好。';

  @override
  String get agoJustNow => '刚刚';

  @override
  String agoSeconds(int n) {
    return '$n 秒前';
  }

  @override
  String agoMinutes(int n) {
    return '$n 分钟前';
  }

  @override
  String agoHours(int n) {
    return '$n 小时前';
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
    return '笔记本已移到 $path。请在其他设备上从那里打开它。';
  }

  @override
  String get syncMovedTitle => '还差一步';

  @override
  String syncMovedBody(String folder) {
    return '你的笔记本现在位于 $folder。';
  }

  @override
  String get syncOpenFolder => '打开文件夹';

  @override
  String syncCouldNotOpen(String path) {
    return '无法打开 $path。';
  }

  @override
  String get syncPickerConfirm => '在这里同步';

  @override
  String get syncPhonePickerFailed => '无法打开文件夹选择器。';

  @override
  String get syncStarting => '正在开始…';

  @override
  String get syncDriveDone => '已添加到 Google 云端硬盘。';

  @override
  String get syncDriveKeepTitle => '保存到 Google 云端硬盘';

  @override
  String get syncDriveKeepBody =>
      '在 Google 云端硬盘中选择一个文件夹，然后点按“使用此文件夹”。之后即可在其他设备上打开这个笔记本。无需登录。';

  @override
  String get syncWorking => '正在处理…';

  @override
  String get syncNotOnDriveYet => '尚未在云端硬盘中';

  @override
  String get syncInGoogleDrive => '在 Google 云端硬盘中';

  @override
  String get syncDriveFailedBody => '你的更改已安全保存在此设备上。能连接到云端硬盘时会发送。';

  @override
  String get syncCheckingDrive => '正在检查云端硬盘…';

  @override
  String syncDriveAllIn(String when) {
    return '已是最新。$when检查过。';
  }

  @override
  String syncDevicesEdited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '过去一个月内有 $count 台设备编辑过它。',
    );
    return '$_temp0';
  }

  @override
  String get syncStatusBackedUp => '已备份';

  @override
  String syncTipSyncedWith(String where) {
    return '已与 $where 同步';
  }

  @override
  String syncTipSyncedDelayed(String where) {
    return '停止输入一分钟后与 $where 同步';
  }

  @override
  String syncDevicesEditedTip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '过去一个月内有 $count 台设备编辑过它',
    );
    return '$_temp0';
  }

  @override
  String get syncTipOpenElsewhere => '在另一台设备上打开即可同步';

  @override
  String get syncTipBackedUp => '已备份，但未同步';

  @override
  String get syncTipLocal => '仅在此设备上。把它放进云盘文件夹即可在其他设备上使用。';

  @override
  String syncTipAlsoCopied(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '另外复制到 $count 个位置',
    );
    return '$_temp0';
  }

  @override
  String get syncDriveOpenOnComputer => '要在另一台设备上打开，请在那里使用“从文件夹打开”。';

  @override
  String get syncCheckDriveNow => '立即检查';

  @override
  String get driveOpenFirst => '请先打开这个笔记本。';

  @override
  String get driveAlready => '这个笔记本已在 Google 云端硬盘中。';

  @override
  String get driveSaving => '正在保存更改…';

  @override
  String get driveChecking => '正在检查文件夹…';

  @override
  String get driveCreating => '正在创建文件夹…';

  @override
  String get driveSendingNotes => '正在发送笔记…';

  @override
  String driveSendingPicture(int done, int total) {
    return '正在发送图片 $done/$total…';
  }

  @override
  String get driveFolderIsNotebook => '该文件夹是一个笔记本。请选择它所在的文件夹，或其他文件夹。';

  @override
  String get driveTooMany => '该文件夹中同名笔记本过多。请选择其他文件夹。';

  @override
  String get driveAddFailed => '无法把笔记本添加到该文件夹。请确认已联网并允许访问，然后重试。';

  @override
  String get syncBackUpHere => '备份到这里';

  @override
  String get syncMirrorHere => '镜像到这里';

  @override
  String get syncNoCloudFolders =>
      '未找到云盘文件夹。请安装 Google 云端硬盘或 OneDrive 等云盘应用，或选择“其他文件夹”。';

  @override
  String get syncGitTitle => '用 git 同步';

  @override
  String get syncAutoPull => '自动接收更改';

  @override
  String get syncAutoPullHint => '接收其他设备上的更改';

  @override
  String get syncNoChanges => '还没有更改。';

  @override
  String syncLastChangeSeen(String when) {
    return '最后一次更改：$when。';
  }

  @override
  String get syncNotWatching => '未在关注更改。';

  @override
  String get syncWatchingAfterSave => '首次保存后开始关注。';

  @override
  String get syncWatchFailed => '无法关注该文件夹的更改。';

  @override
  String syncWorkingFileTitle(String folder) {
    return '工作文件位于 $folder';
  }

  @override
  String get syncWorkingFileBody => '同步这个文件可能损坏笔记本。把它移到此设备上是安全的，笔记仍会继续同步。';

  @override
  String get syncMoveWorkingFileOut => '移动工作文件';

  @override
  String get syncWorkingFileDetails =>
      '容器是一个 WAL 模式的 SQLite 数据库。它的 -wal 和 -shm 附属文件与主文件分开复制，因此不同步复制它们的客户端可能产生一个仍能通过 PRAGMA integrity_check 的撕裂数据库（ADR-0006 §2）。移动时会把文件复制到你的工作区，先对 WAL 做检查点，比较两份副本的 SHA-256，然后才删除原文件及其附属文件。.onotebook 文件夹不受影响。';

  @override
  String get syncWorkingFileMoved => '已把工作文件移到此设备。';

  @override
  String syncInYourFolder(String folder) {
    return '位于 $folder';
  }

  @override
  String get syncNoOtherDevice => '要在另一台设备上使用，请在那里从同一文件夹打开。';

  @override
  String get syncMoveElsewhere => '移到别处';

  @override
  String get syncBackup => '备份';

  @override
  String get syncMirror => '镜像';

  @override
  String syncMirrorUnreachable(String reason) {
    return '上次复制失败。$reason';
  }

  @override
  String get syncRemoveCopy => '不再复制到这里';

  @override
  String get syncAddMirror => '添加镜像';

  @override
  String get syncAddBackup => '添加备份';

  @override
  String syncCopiedTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已复制到 $count 个位置。',
    );
    return '$_temp0';
  }

  @override
  String syncCopiesUnreachable(int bad, int total) {
    return '$total 个位置中有 $bad 个未能复制。请查看上方列表。';
  }

  @override
  String get syncRunNow => '立即复制';

  @override
  String get syncUse => '使用';

  @override
  String get syncMeasuring => '正在测量…';

  @override
  String get syncCouldNotTidy => '无法释放空间。';

  @override
  String get syncStorageUndo => '撤销存储更新';

  @override
  String get syncStorageUpdate => '更新存储方式';

  @override
  String get syncStorageUpdated => '存储方式已更新。';

  @override
  String get syncStorageReverted => '存储更新已撤销。';

  @override
  String get syncUpdateTitle => '要更新存储方式吗？';

  @override
  String get syncUpdateBody =>
      '工作文件会移到这台设备上的隐藏位置。如果笔记本文件夹没有包含全部内容，则不会做任何更改。\n\n你的页面、文件、回收站、同步、备份和早期版本都保持不变。\n\n每页旧的十分钟副本会被永久删除。其余更改可以在这里撤销。';

  @override
  String get syncUpdateIt => '更新';

  @override
  String get syncUndoTitle => '要撤销存储更新吗？';

  @override
  String get syncUndoBody =>
      '工作文件会回到旧版 Openote 查找它的位置。你的笔记不会改变。\n\n已删除的页面副本无法恢复。';

  @override
  String get syncPutBack => '撤销更新';

  @override
  String get syncNotCreatedYet => '尚未创建';

  @override
  String get syncThisComputer => '这台设备';

  @override
  String get syncLookingThroughNotes => '正在检查视频…';

  @override
  String get syncVideosAllUsed => '没有未使用的视频。';

  @override
  String syncVideosUnused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个未使用的视频',
    );
    return '$_temp0';
  }

  @override
  String get syncVideosCaveat => '仍在任何地方使用的视频会被保留，最近一个月添加的视频也会保留。此操作无法撤销。';

  @override
  String syncFreed(String size) {
    return '已释放 $size。';
  }

  @override
  String get syncDeleteVideos => '删除视频';

  @override
  String get syncLooking => '正在检查文件…';

  @override
  String get syncNoLeftovers => '没有未使用的文件。';

  @override
  String syncLeftovers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个未使用的文件',
    );
    return '$_temp0';
  }

  @override
  String get syncSharedFolder => '云端文件夹';

  @override
  String get syncLeftoversCaveat => '云端文件夹中的文件会被保留，因为其他设备可能在使用它们。';

  @override
  String get syncDeleteLeftovers => '删除文件';

  @override
  String get syncGitPublicKey => '这是公钥。请选择末尾没有“.pub”的文件。';

  @override
  String get syncGitMissing => '从 git-scm.com 安装 git 后即可使用。';

  @override
  String get syncGitIntro => '在你工作时把笔记发送到 git 仓库。';

  @override
  String get syncGitSwitch => '用 git 同步';

  @override
  String get syncGitOrExisting => '或使用你自己的';

  @override
  String get syncGitRemoteLabel => '远程地址';

  @override
  String get syncGitRemoteHelper => '留空则仅在此设备上保留历史记录';

  @override
  String get syncGitUsualKey => '常用密钥';

  @override
  String get syncGitOtherKey => '选择密钥';

  @override
  String get syncGitChange => '更改';

  @override
  String get syncGitUsualKeyBack => '使用常用密钥';

  @override
  String get syncGitKeyNote => '仅当此服务器使用不同密钥时需要。';

  @override
  String get syncGitSyncing => '正在同步…';

  @override
  String get syncGitSyncNow => '立即同步';

  @override
  String syncGitSignedIn(String login) {
    return '已以 $login 身份登录。令牌保存在此设备的密码存储中，只会发送给 GitHub。';
  }

  @override
  String get syncGitNoPassword => 'Openote 使用此设备上已有的 git 登录。';

  @override
  String get syncGhTitle => '把这个笔记本放到 GitHub 上';

  @override
  String get syncGhIntro => 'Openote 可以为你创建仓库。请先在 GitHub 上创建令牌。';

  @override
  String syncGhNoBrowser(String url) {
    return '无法打开浏览器。请前往 $url 创建令牌。';
  }

  @override
  String get syncGhConnect => '连接 GitHub';

  @override
  String get syncGhPasteSteps =>
      '在页面底部按“Generate token”，然后把令牌粘贴到这里。它只请求“repo”权限。';

  @override
  String get syncGhPasteLabel => '令牌';

  @override
  String get syncGhChecking => '正在检查…';

  @override
  String get syncGhConnectButton => '连接';

  @override
  String get syncGhRepoName => '仓库名称';

  @override
  String get syncGhPrivate => '私有';

  @override
  String get syncGhPrivateYes => '只有你能看到';

  @override
  String get syncGhPublicWarn => '互联网上任何人都能阅读这些笔记。';

  @override
  String get syncGhCreate => '创建仓库';

  @override
  String get syncGhSignOut => '退出登录';

  @override
  String get gitPasteToken => '请粘贴你的 GitHub 令牌。';

  @override
  String get gitTokenRejected => 'GitHub 未接受该令牌。请确认它完整且未过期。';

  @override
  String get gitTokenNotSaved => '无法将令牌保存到此设备的密码存储中，因此未登录。';

  @override
  String get gitTokenNotSavedLinux => '安装“libsecret-tools”通常可以解决。';

  @override
  String get gitTokenNoCreate => '该令牌无法创建仓库。它需要“repo”权限。';

  @override
  String get gitConnectFirst => '请先连接 GitHub。';

  @override
  String get gitOpenFirst => '请先打开一个笔记本。';

  @override
  String get gitCreating => '正在创建仓库…';

  @override
  String gitSending(String name) {
    return '正在发送到 $name…';
  }

  @override
  String gitSent(String name) {
    return '已发送到 $name。';
  }

  @override
  String gitCreatedNotSent(String name, String reason) {
    return '已创建 $name，但无法发送笔记。请按“立即同步”。$reason';
  }

  @override
  String gitCreateFailed(String reason) {
    return '无法创建仓库。$reason';
  }

  @override
  String get gitNameTaken => '该名称已被使用。请换一个。';

  @override
  String gitUnreachable(String reason) {
    return '无法连接 GitHub。$reason';
  }

  @override
  String get gitBadReply => '无法读取 GitHub 的回复。';

  @override
  String gitRefused(String reason) {
    return 'GitHub 拒绝了这些信息。$reason';
  }

  @override
  String gitHubError(int code, String reason) {
    return 'GitHub 错误 $code。$reason';
  }

  @override
  String gitSyncFailed(String reason) {
    return '无法同步。$reason';
  }

  @override
  String get gitTokenExpired => 'GitHub 拒绝了此设备的令牌。请在“笔记本 ▸ 高级”中重新连接 GitHub。';

  @override
  String get gitNeedsToken => '要发送更改，请在此设备的“笔记本 ▸ 高级”中连接 GitHub。';

  @override
  String gitRepoDescription(String title) {
    return 'Openote 笔记本：$title';
  }

  @override
  String get joinGitTitle => '从 git 打开';

  @override
  String get joinGitBody => '粘贴一个 Openote 笔记本仓库的地址。之后会一直保持同步。';

  @override
  String get joinGitAddress => '仓库地址';

  @override
  String joinGitSignedIn(String login) {
    return '已以 $login 身份登录。';
  }

  @override
  String get joinGitNeedsAccount => '私有仓库请先在“笔记本 ▸ 高级”中连接 GitHub。';

  @override
  String get joinGitDownloading => '正在下载…';

  @override
  String get joinGitPasteAddress => '请粘贴仓库地址。';

  @override
  String get joinGitNotNotebook => '该仓库不是 Openote 笔记本。';

  @override
  String get joinGitNeedsSignIn => '该仓库需要登录。请连接 GitHub 后重试。';

  @override
  String get joinGitNotFound => '找不到该仓库。请检查地址和已登录的账户。';

  @override
  String get joinGitUnreachable => '无法访问该地址。请检查网络连接。';

  @override
  String joinGitFetchFailed(String reason) {
    return '无法下载。$reason';
  }

  @override
  String get syncNameSaveFailed => '无法保存该名称。';

  @override
  String get deviceWindows => 'Windows 设备';

  @override
  String get deviceLinux => 'Linux 设备';

  @override
  String get deviceAndroid => 'Android 设备';

  @override
  String get deviceApple => 'iPhone 或 iPad';

  @override
  String get deviceOther => '其他设备';

  @override
  String get syncNameLabel => '设备名称';

  @override
  String get syncNameNote => '共享笔记本的人会在你的更改旁看到这个名称。';

  @override
  String get cloudCaveatGoogleDrive =>
      '右键点击笔记本文件夹 ▸“离线访问”▸“可离线使用”，笔记打开更快，没有网络也能打开。';

  @override
  String get cloudCaveatGoogleDriveMac =>
      '右键点击笔记本文件夹 ▸“可离线使用”，笔记打开更快，没有网络也能打开。';

  @override
  String get cloudCaveatOneDrive => '右键点击笔记本文件夹 ▸“始终保留在此设备上”，笔记打开更快，没有网络也能打开。';

  @override
  String get cloudCaveatOneDriveMac =>
      '右键点击笔记本文件夹 ▸“始终保留在此设备上”，笔记打开更快，没有网络也能打开。';

  @override
  String get cloudCaveatICloud =>
      '按住 Control 键点按笔记本文件夹 ▸“保留下载”，笔记打开更快，没有网络也能打开。';

  @override
  String get cloudCaveatDropbox => '右键点击笔记本文件夹 ▸“设为可离线访问”，笔记打开更快，没有网络也能打开。';

  @override
  String cloudCaveatOther(String service) {
    return '在 $service 中让笔记本文件夹保持可离线使用，笔记打开更快，没有网络也能打开。';
  }

  @override
  String get nbdDifferentFolder => '其他文件夹';

  @override
  String get nbdMoveFolder => '移到文件夹';

  @override
  String get nbdBackups => '备份';

  @override
  String get nbdAdvanced => '高级';

  @override
  String get nbdGitOpenFirst => '打开这个笔记本以设置 git。';

  @override
  String get nbdOnlyHereHint => '把它放进云盘文件夹，就能在其他设备上使用。';

  @override
  String nbdDuplicateFailed(String reason) {
    return '无法制作笔记本的副本。$reason';
  }

  @override
  String get nbdYourCloud => '你的云盘';

  @override
  String nbdRemoveBody(String service) {
    return '它仍保留在 $service 和你的其他设备上。可从“在你的云盘中找到”重新打开。';
  }

  @override
  String get nbRemoveElsewhereBody => '它仍保留在你的其他设备上。';

  @override
  String get nbdOnlyNotebook => '这是你唯一的笔记本。请先添加另一个。';

  @override
  String get nbdRefuseUnsaved => '无法保存你最近的更改，因此没有移除笔记本。';

  @override
  String nbdRefuseUnsent(String service) {
    return '你最近的更改还没有到达 $service，因此没有移除笔记本。联网后再试一次。';
  }

  @override
  String get nbdRefuseNotCloud => '没有移除笔记本。它不在云盘文件夹中，移除后将无法再次打开。';

  @override
  String nbdBinTitle(String title) {
    return '要把“$title”移到回收站吗？';
  }

  @override
  String nbdBinBody(int days) {
    return '你可以在 $days 天内恢复它。';
  }

  @override
  String nbdBinBodyShared(int days, String service) {
    return '它会在这台设备的回收站保留 $days 天。除非你在所有位置删除它，否则它仍保留在 $service 和你的其他设备上。';
  }

  @override
  String get nbdHide => '从侧边栏隐藏';

  @override
  String get nbdShow => '在侧边栏显示';

  @override
  String nbdColour(String name) {
    return '颜色：$name';
  }

  @override
  String get colourCoral => '珊瑚';

  @override
  String get colourBrass => '黄铜';

  @override
  String get colourLime => '青柠';

  @override
  String get colourFern => '蕨绿';

  @override
  String get colourSky => '天蓝';

  @override
  String get colourInk => '墨蓝';

  @override
  String get colourOrchid => '兰紫';

  @override
  String get colourRose => '玫红';

  @override
  String get nbmOnThisComputer => '这台设备上';

  @override
  String get nbmFound => '在你的云盘中找到';

  @override
  String get nbmWhereLooks => 'Openote 的查找位置';

  @override
  String get nbmLooksIntro => 'Openote 只在勾选的文件夹中查找。取消勾选不会改变文件夹里的内容。';

  @override
  String get nbmAddFolder => '添加文件夹';

  @override
  String get nbmThisComputerOnly => '仅这台设备';

  @override
  String get nbmCheck => '检查笔记本';

  @override
  String get nbmImport => '导入';

  @override
  String get nbmAdd => '添加笔记本';

  @override
  String get nbmNewEmpty => '新建笔记本';

  @override
  String get nbmKeepLargest => '最大';

  @override
  String get nbmOpenNow => '当前打开';

  @override
  String get settingsNotebooks => '笔记本与同步';

  @override
  String get settingsNotebooksHint => '每个笔记本存放在哪里，以及如何同步。';

  @override
  String get navNotebooksHeader => '笔记本';

  @override
  String navFoldNotebook(String name) {
    return '折叠 $name';
  }

  @override
  String navUnfoldNotebook(String name) {
    return '展开 $name';
  }

  @override
  String get navNotebookSynced => '已同步';

  @override
  String get navNotebookMenu => '笔记本菜单';

  @override
  String get navNotebooksPlace => '管理';

  @override
  String get navRevealHidden => '显示隐藏的笔记本';

  @override
  String get navTuckHidden => '重新隐藏';

  @override
  String get navHidePages => '隐藏侧边栏';

  @override
  String get navShowPages => '显示页面';

  @override
  String get nbmDragToReorder => '拖动排序';

  @override
  String get nbdSpaceTitle => '文件和空间';

  @override
  String nbdSpaceTotal(String size) {
    return '共 $size';
  }

  @override
  String get nbdPartVideos => '视频';

  @override
  String get nbdPartChanges => '更改';

  @override
  String get nbdPartPages => '页面';

  @override
  String get nbdSpaceKeep => '请勿自行删除这些文件。这可能会损坏笔记本，导致笔记丢失。';

  @override
  String nbdHalfSynced(String folder) {
    return '这个笔记本只有一部分在 $folder 中，因此没有同步。请把它移到其他文件夹。';
  }

  @override
  String get nbdTidyUp => '整理';

  @override
  String get nbdServerHeading => '你自己的服务器';

  @override
  String get nbdOwnServer =>
      '将 Syncthing、Nextcloud 或 rsync 指向笔记本的文件夹。任何能复制文件的工具都可以。';

  @override
  String get nbdLocations => '位置';

  @override
  String get nbdLocFile => '工作文件';

  @override
  String get nbdLocFolder => '笔记本文件夹';

  @override
  String get nbdStorageHeading => '存储';

  @override
  String get expTitle => '导出';

  @override
  String get expScopePage => '页面';

  @override
  String get expScopeSection => '分区';

  @override
  String get expScopeGroup => '分区组';

  @override
  String get expScopeNotebook => '笔记本';

  @override
  String expWholePageGroup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '此页面及其 $count 个子页面',
    );
    return '$_temp0';
  }

  @override
  String expPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 页',
    );
    return '$_temp0';
  }

  @override
  String get expNow => '当前状态的副本。';

  @override
  String get expPdf => 'PDF';

  @override
  String get expPdfLine => '一个文档，页面按顺序排列。';

  @override
  String get expMd => 'Markdown';

  @override
  String get expMdLine => '压缩包中的纯文本文件。不含手写和绘图。';

  @override
  String get expOpenote => 'Openote 文件';

  @override
  String get expOpenoteLine => '在 Openote 中作为新笔记本打开。内容完整。';

  @override
  String get expMore => '单页的更多格式';

  @override
  String get expSave => '另存为';

  @override
  String get expNothing => '没有可导出的内容。';

  @override
  String expLockedOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已排除 $count 个锁定的页面。',
    );
    return '$_temp0';
  }

  @override
  String get expMissing => '有些文件尚未从云端同步过来，因此副本中没有它们。';

  @override
  String expWorking(int done, int total) {
    return '正在导出第 $done 页，共 $total 页…';
  }

  @override
  String get navMenuExport => '导出';

  @override
  String get nbmOpenCopy => '打开 Openote 文件';

  @override
  String copyArrived(String title) {
    return '已将“$title”作为新笔记本打开。';
  }

  @override
  String get copyUnreadable => '这不是 Openote 文件，或文件已损坏。未添加任何内容。';

  @override
  String get copyNewer => '该文件由较新版本的 Openote 创建。请更新 Openote 后再打开。';

  @override
  String get copyEmpty => '该文件没有页面。未添加任何内容。';

  @override
  String get nbdFreeUp => '释放空间';

  @override
  String get nbdFreeingUp => '正在释放空间…';

  @override
  String get nbdFreeUpTitle => '要释放空间吗？';

  @override
  String get nbdFreeUpBody =>
      '这会让工作文件变小。你的页面不会有任何变化。\n\nOpenote 会先检查每张图片是否已安全保存在笔记本文件夹中。\n\n然后列出未使用的视频和文件供你选择。';

  @override
  String get nbdFreeUpNothing => '没有可释放的空间。';

  @override
  String dropMoveToNotebook(String notebook) {
    return '移到“$notebook”';
  }

  @override
  String navMoveDone(String name, String notebook) {
    return '已将“$name”移到“$notebook”。原笔记本的回收站里有一份副本。';
  }

  @override
  String navMoveUnreadable(String name) {
    return '无法移动“$name”，因为其中的一些文件无法读取。没有任何更改。';
  }

  @override
  String get navMoveReadOnly => '无法移动。其中一个笔记本由较新的 Openote 创建。请更新 Openote 后再试。';

  @override
  String navMoveAlreadyThere(String name) {
    return '无法移动“$name”。该笔记本中已有一份副本。';
  }

  @override
  String navMoveFailed(String name) {
    return '无法移动“$name”。它仍在原处。';
  }

  @override
  String dropMoveToEndOfNotebook(String notebook) {
    return '移到“$notebook”的末尾';
  }

  @override
  String expSizeAbout(String size) {
    return '保存后约 $size';
  }

  @override
  String get expMdFolder => '保存为文件夹而不是 zip';

  @override
  String get nbdPartVideosTip => '视频和录音';

  @override
  String get nbdPartChangesTip => '每次更改，保留用于历史记录和同步';

  @override
  String get nbdPartPagesTip => '你的页面，可随时打开';

  @override
  String get syncAddMirrorTip => '放在别处的一份最新副本';

  @override
  String get syncAddBackupTip => '带日期的副本，越近越密';

  @override
  String backupEveryMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '每 $count 分钟',
      one: '每分钟',
    );
    return '$_temp0';
  }

  @override
  String backupEveryHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '每 $count 小时',
      one: '每小时',
    );
    return '$_temp0';
  }

  @override
  String backupEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '每 $count 天',
      one: '每天',
    );
    return '$_temp0';
  }

  @override
  String backupEveryWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '每 $count 周',
      one: '每周',
    );
    return '$_temp0';
  }

  @override
  String backupKeepCopies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '保留 $count 份',
    );
    return '$_temp0';
  }

  @override
  String binBackupsGoToo(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '它在 $folder 中的 $count 份备份也会被删除。',
    );
    return '$_temp0';
  }

  @override
  String get binBackupsStay => '它在这台设备上的备份也会保留。';

  @override
  String get binEmptyBackupsToo => '其中笔记本的备份也会被删除。';

  @override
  String get versionsTitle => '早期版本';

  @override
  String versionsOf(String name) {
    return '“$name”';
  }

  @override
  String get versionsNow => '现在';

  @override
  String get versionsNowBody => '这是现在的样子。选择更早的时间来比较。';

  @override
  String get versionsYesterday => '昨天';

  @override
  String versionsWhen(String day, String time) {
    return '$day $time';
  }

  @override
  String versionsTimeRange(String start, String end) {
    return '$start 至 $end';
  }

  @override
  String get versionsPageMade => '页面已创建';

  @override
  String get versionsSectionMade => '分区已创建';

  @override
  String get versionsGroupMade => '组已创建';

  @override
  String versionsPagesTouched(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 页',
    );
    return '$_temp0';
  }

  @override
  String get versionsReading => '正在读取历史记录…';

  @override
  String get versionsNoneTitle => '还没有早期版本';

  @override
  String get versionsNoneBody => '内容更改后会显示在这里。';

  @override
  String versionsLockedTitle(String name) {
    return '“$name”已锁定';
  }

  @override
  String get versionsLockedBody => '解锁后即可查看早期版本。';

  @override
  String get versionsCantTitle => '无法从历史记录重建';

  @override
  String get versionsCantBody => '没有更改任何内容。这些备份包含该笔记本，每份都会作为新笔记本打开。';

  @override
  String get versionsCantNoBackups => '没有更改任何内容。在“文件和空间”中添加备份以保留副本。';

  @override
  String get versionsSame => '与现在没有不同。';

  @override
  String versionsBoxesDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '现在有 $count 个框不同。',
    );
    return '$_temp0';
  }

  @override
  String versionsPagesDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '现在有 $count 页不同。',
    );
    return '$_temp0';
  }

  @override
  String versionsSectionsDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '现在有 $count 个分区不同。',
    );
    return '$_temp0';
  }

  @override
  String versionsBoxesAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '此后添加了 $count 个框。',
    );
    return '$_temp0';
  }

  @override
  String get versionsShowChanges => '显示更改';

  @override
  String get versionsChanged => '此后已更改';

  @override
  String get versionsRemoved => '此后已移除';

  @override
  String get versionsAdded => '此后已添加';

  @override
  String get versionsMoved => '此后已移动';

  @override
  String get versionsRestored => '已恢复';

  @override
  String versionsNowIn(String name) {
    return '现在位于“$name”';
  }

  @override
  String get versionsInBin => '在回收站中';

  @override
  String versionsAndSubpages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '以及 $count 个子页面',
    );
    return '$_temp0';
  }

  @override
  String versionsInsideDifferent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 页不同',
    );
    return '$_temp0';
  }

  @override
  String get versionsShow => '显示当时的样子';

  @override
  String get versionsRestoreCopy => '恢复为副本';

  @override
  String get versionsRestoreAll => '全部恢复';

  @override
  String versionsConfirmTitle(String name, String when) {
    return '将“$name”恢复到 $when？';
  }

  @override
  String versionsConfirmBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 页恢复为当时的样子。',
    );
    return '$_temp0';
  }

  @override
  String versionsConfirmReturns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个页面或分区会回来。',
    );
    return '$_temp0';
  }

  @override
  String versionsConfirmToBin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个页面或分区会移到回收站。',
    );
    return '$_temp0';
  }

  @override
  String get versionsConfirmUndo => '你可以撤销此操作。';

  @override
  String versionsRestoredNotice(String name, String when) {
    return '已将“$name”恢复到 $when。';
  }

  @override
  String versionsCopyName(String name, String date) {
    return '$name（$date）';
  }

  @override
  String versionsCopiedNotice(String name, String date) {
    return '已复制“$name”在 $date 时的样子。';
  }

  @override
  String get backupNoNotebook => '无法打开此备份，因为它没有笔记本文件。没有更改任何内容。请尝试更新的备份。';

  @override
  String get backupsHeading => '备份';

  @override
  String backupCopies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 份带日期的副本',
    );
    return '$_temp0';
  }

  @override
  String get versionsUndoChangedSince => '无法撤销，因为此后已有更改。没有更改任何内容。请改从“早期版本”恢复。';

  @override
  String get versionsUndoFailed => '无法撤销。没有更改任何内容。请改从“早期版本”恢复。';

  @override
  String get versionsChangedSinceOpen => '自你打开后，这里已有更改。对比已更新。';

  @override
  String get backupOnThisDevice => '在这台设备上';

  @override
  String get versionsRestoreBox => '恢复此框';

  @override
  String get saveProblemListLocked =>
      '较新的 Openote 最近使用过你的笔记本列表。你现在添加、重命名或删除的笔记本会在下次启动时被忘记。\n\n请更新 Openote 来解决这个问题。';

  @override
  String get listRepaired => '你的笔记本列表已自动修复。';

  @override
  String get storageNeedsUpdate => '请先更新 Openote。没有做任何更改。';

  @override
  String get storageNoFolder => '无法打开笔记本文件夹。没有做任何更改。';

  @override
  String storagePicturesNotSafe(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 张图片或绘图尚未安全保存在笔记本文件夹中。请让笔记本保持打开一分钟，然后重试。',
    );
    return '$_temp0';
  }

  @override
  String get storageReopen => '请关闭笔记本，再次打开，然后重试。';

  @override
  String get storageNotOpen => '请先打开笔记本。';

  @override
  String get storageBusy => 'Openote 正在处理一个笔记本。请等它完成后重试。';

  @override
  String get storageNoSpaceCheck => '无法检查可用空间，因此没有做任何更改。';

  @override
  String storageNeedsSpace(String needed, String free) {
    return '这需要 $needed 可用空间，而磁盘只有 $free。没有做任何更改。';
  }

  @override
  String get storageInUse => '有其他程序正在使用这个笔记本。请关闭它，然后重试。';

  @override
  String get storageFreeUpFailed => '无法完成释放空间。你的图片和绘图是安全的。';

  @override
  String get storageAlreadyUpdated => '已经更新过了。';

  @override
  String get storageAlreadyUndone => '已经撤销过了。';

  @override
  String get storageHistoryUnreadable => '无法读取笔记本的历史记录。没有做任何更改。';

  @override
  String get storageNoHistory => '还没有历史记录。请先更改一些内容，然后重试。';

  @override
  String storageHistoryMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '历史记录缺少 $count 个页面或分区，因此没有做任何更改。',
    );
    return '$_temp0';
  }

  @override
  String get storageUpdateFailed => '无法更新存储方式。你的笔记没有改变。';

  @override
  String get storageUndoFailed => '无法撤销更新。你的笔记没有改变。';

  @override
  String get storagePartUnreadable => '无法读取这个笔记本的部分内容，因此没有移除任何东西。请稍后重试。';

  @override
  String get storageStillSaving => '仍在保存。请稍后重试。';

  @override
  String get storageChangesArriving => '仍有更改正在传来。请稍后重试。';

  @override
  String get storageDeletionsUnreadable => '无法检查最近的删除记录，因此没有移除任何视频。';

  @override
  String get storageShrinkFailed => '无法压缩手写内容。';

  @override
  String get storageUpdatingTables => '正在更新表格…';

  @override
  String get storageShrinkingHandwriting => '正在压缩手写内容…';

  @override
  String get storageHandwritingShrunk => '手写内容已压缩。';

  @override
  String get barHeading2 => '标题 2';

  @override
  String get barHeading3 => '标题 3';

  @override
  String get eraserArea => '区域';

  @override
  String get eraserStroke => '笔画';

  @override
  String get inkShapeFreehand => '手绘';

  @override
  String get inkShapeLine => '直线（按住 Shift 保持笔直）';

  @override
  String get inkShapeArrow => '箭头（按住 Shift 保持笔直）';

  @override
  String get inkShapeRectangle => '矩形（按住 Shift 画正方形）';

  @override
  String get inkShapeEllipse => '椭圆（按住 Shift 画圆）';

  @override
  String get inkShapeTriangle => '三角形';

  @override
  String get colourAutomatic => '自动';

  @override
  String get colourAutomaticTip => '浅色页面上用深色，深色页面上用浅色';

  @override
  String get colourMore => '更多颜色';

  @override
  String get colourSuggested => '推荐';

  @override
  String get colourGrid => '颜色';

  @override
  String get colourMine => '我的颜色';

  @override
  String get colourMineAdd => '调配颜色';

  @override
  String get colourKept => '会保存在“我的颜色”中';

  @override
  String get colourUse => '使用';

  @override
  String get colourRemove => '移除';

  @override
  String get colourRemoveTip => '从“我的颜色”中移除';

  @override
  String get colourRemoved => '已移除颜色';

  @override
  String get colourNoHighlight => '无高亮';

  @override
  String get colourNoBackground => '无背景';

  @override
  String get colourBrightness => '亮度';

  @override
  String get colourWheel => '色轮';

  @override
  String get colourBlue => '蓝色';

  @override
  String get colourRed => '红色';

  @override
  String get colourGreen => '绿色';

  @override
  String get colourPurple => '紫色';

  @override
  String get colourGold => '金色';

  @override
  String get colourYellow => '黄色';

  @override
  String get colourPink => '粉色';

  @override
  String get touchDrawAutoTip => '用过笔之后，手指就不再绘图';

  @override
  String get colourHighlightTitle => '高亮颜色';

  @override
  String get fontSearch => '搜索字体';

  @override
  String get fontNoMatch => '没有匹配的字体。';

  @override
  String get fontDefault => '默认';

  @override
  String get fontSample => '天地玄黄，宇宙洪荒。日月盈昃，辰宿列张。';

  @override
  String get objectRowSwitchToCanvas => '切换到画布';

  @override
  String get objectRowSwitchToPages => '切换到分页';

  @override
  String get barUpdateOpenote => '更新 Openote';

  @override
  String get barMore => '更多';

  @override
  String get menuPin => '固定';

  @override
  String get menuUnpin => '取消固定';

  @override
  String get menuPinAllPdf => '固定所有 PDF 页面';

  @override
  String get menuUnpinAllPdf => '取消固定所有 PDF 页面';

  @override
  String menuPinnedPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已固定 $count 页。',
    );
    return '$_temp0';
  }

  @override
  String menuUnpinnedPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已取消固定 $count 页。',
    );
    return '$_temp0';
  }

  @override
  String get menuSavePicture => '图片另存为';

  @override
  String get menuOpenPdf => '打开 PDF';

  @override
  String get menuShowAsWindow => '显示为窗口';

  @override
  String get menuChangeToLink => '改为链接';

  @override
  String get menuBackgroundColour => '背景颜色';

  @override
  String get menuRemoveBackground => '移除背景';

  @override
  String get menuCut => '剪切';

  @override
  String get menuPaste => '粘贴';

  @override
  String get menuGroup => '组合';

  @override
  String get menuUngroup => '取消组合';

  @override
  String get menuBringToFront => '置于顶层';

  @override
  String get menuSendToBack => '置于底层';

  @override
  String get menuDelete => '删除';

  @override
  String get menuDeleteKey => 'Del';

  @override
  String get pageBackground => '页面背景';

  @override
  String get pictureNotHere => '这张图片还没同步过来。同步完成后再试。';

  @override
  String get pdfNotHere => '这个 PDF 还没同步过来。同步完成后再试。';

  @override
  String savedTo(String path) {
    return '已保存到 $path。';
  }

  @override
  String get dropToAdd => '松开即可添加';

  @override
  String dropAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已添加 $count 项。',
    );
    return '$_temp0';
  }

  @override
  String get dropNoFolders => '无法添加文件夹。请改为拖入文件。';

  @override
  String get dropFailed => '无法添加。';

  @override
  String linkCouldNotOpen(String address) {
    return '无法打开 $address。';
  }

  @override
  String get windowTitle => '窗口';

  @override
  String get windowExplain => '实时显示另一页面的一部分。';

  @override
  String get windowFindPage => '查找页面';

  @override
  String get windowNoMatch => '没有匹配的页面。';

  @override
  String get windowChangePage => '更换页面';

  @override
  String windowDragOver(String title) {
    return '在“$title”上拖动，选择要显示的内容。';
  }

  @override
  String windowThisPage(String title) {
    return '$title（本页）';
  }

  @override
  String get windowWholePage => '整个页面';

  @override
  String get windowDragArea => '拖动以选择区域';

  @override
  String get windowAreaChosen => '已选择区域';

  @override
  String get windowInsert => '插入窗口';

  @override
  String get windowNewer => '请更新 Openote 以查看此窗口。';

  @override
  String get windowPageDeleted => '此窗口的页面已被删除。';

  @override
  String get windowOwnPage => '窗口无法显示它所在的整个页面。';

  @override
  String get windowNothingYet => '暂无内容。';

  @override
  String get windowHasPasscode => '此页面设有密码。';

  @override
  String windowOpen(String title) {
    return '打开“$title”';
  }

  @override
  String get windowInBin => '此页面在回收站中';

  @override
  String windowDeletedTitle(String title) {
    return '$title（已删除）';
  }

  @override
  String get windowDeletedPage => '已删除的页面';

  @override
  String get panelTags => '标记';

  @override
  String get panelOutline => '大纲';

  @override
  String get panelLinks => '链接';

  @override
  String panelClose(String panel) {
    return '关闭$panel';
  }

  @override
  String a11yCodeBox(String code) {
    return '代码框。$code';
  }

  @override
  String a11yEquation(String equation) {
    return '公式。$equation';
  }

  @override
  String a11yFile(String name) {
    return '文件：$name';
  }

  @override
  String a11yFlashcard(String question) {
    return '记忆卡：$question';
  }

  @override
  String a11yGraph(String equation) {
    return '$equation 的图像';
  }

  @override
  String a11yEvaluate(String equation) {
    return '计算 $equation';
  }

  @override
  String get a11yUnknownBox => '未知框';

  @override
  String get pageTitleHint => '页面标题';

  @override
  String pageTitleA11y(String title) {
    return '页面标题：$title';
  }

  @override
  String canvasDuplicate(String keys) {
    return '制作副本 ($keys)';
  }

  @override
  String get tableHeader => '表头';

  @override
  String dateDayFullYear(
      String weekday, String day, String month, String year) {
    return '$year年$month$day日 $weekday';
  }

  @override
  String get exportPageFailed => '此页面无法导出。请在 Openote 中打开它并单独导出。';

  @override
  String expPagesPictured(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个页面无法正常绘制，已作为图片导出。',
    );
    return '$_temp0';
  }

  @override
  String expPagesNotExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个页面无法导出。请逐个打开并单独导出。',
    );
    return '$_temp0';
  }

  @override
  String get planUntitledSection => '无标题分区';

  @override
  String get planRepeats => '重复事件。之后的日期未显示。';

  @override
  String get planOnline => '在线';

  @override
  String get calNoAddress => '请粘贴日历地址。';

  @override
  String get calUnreadableFile => '无法读取该文件。';

  @override
  String get calNotAddress => '这不是网址。';

  @override
  String calTooBig(String size) {
    return '该日历太大。上限为 $size MB。';
  }

  @override
  String get calNotCalendar => '该地址不是日历。';

  @override
  String get calNeedsPassword =>
      '该日历需要密码。请改用它的私密地址。在 Google 日历中：设置 ▸ 你的日历 ▸“iCal 格式的私密地址”。';

  @override
  String get calNotFound => '该地址没有内容。请检查它是否已过期。';

  @override
  String get calBusy => '日历服务器繁忙。请几分钟后重试。';

  @override
  String get calServerProblem => '日历服务器出现问题。请稍后重试。';

  @override
  String calStatus(String code) {
    return '无法加载日历（错误 $code）。';
  }

  @override
  String get calUnreachable => '无法访问该地址。请检查地址和网络连接。';

  @override
  String get calInsecure => '无法安全连接到该服务器。';

  @override
  String get calTimeout => '服务器响应超时。';

  @override
  String get calUnfinished => '日历未下载完成。请下载 .ics 文件，并在此粘贴其位置。';

  @override
  String get calUnknown => '无法加载日历。';

  @override
  String get exportFolderExists => '该文件夹已存在。';

  @override
  String get importThisFolder => '导入此文件夹';

  @override
  String get exportColumn => '列';

  @override
  String get exportWindowLocked => '指向锁定页面的窗口';

  @override
  String exportWindowOnto(String title) {
    return '窗口：$title';
  }

  @override
  String get exportMdNoDrawing => 'Markdown 无法显示此页面的绘图。请导出为 PDF 查看。';

  @override
  String get importTitle => '正在导入笔记';

  @override
  String get importArriveNote => '页面一到就会出现在侧边栏中，可以立即使用。';

  @override
  String get importHide => '隐藏';

  @override
  String get importStop => '停止导入';

  @override
  String importPagesOf(int done, int total) {
    return '$done / $total 页';
  }

  @override
  String get importFailedTitle => '导入失败';

  @override
  String get importCancelledTitle => '导入已取消';

  @override
  String get importReadyTitle => '笔记本已就绪';

  @override
  String get importOpenNotebook => '打开笔记本';

  @override
  String get importNoLocation => '无法读取该文件。';

  @override
  String importFileDone(String what) {
    return '已导入 $what。';
  }

  @override
  String importFileDoneSkipped(String what, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已导入 $what。有 $count 个分区无法读取。',
    );
    return '$_temp0';
  }

  @override
  String get importNothingReadable => '该文件中没有可读取的内容。';

  @override
  String get importFileFailed => '无法导入该文件。';

  @override
  String importLostSections(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个分区（将重试）',
    );
    return '$_temp0';
  }

  @override
  String importLostPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个页面（将重试）',
    );
    return '$_temp0';
  }

  @override
  String importLostInk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个页面上的手写内容',
    );
    return '$_temp0';
  }

  @override
  String importLostPictures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 张图片',
    );
    return '$_temp0';
  }

  @override
  String importLostFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个文件',
    );
    return '$_temp0';
  }

  @override
  String arrivalPages(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n 个页面',
    );
    return '$_temp0';
  }

  @override
  String arrivalPictures(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n 张图片',
    );
    return '$_temp0';
  }

  @override
  String arrivalStrokes(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n 笔手写',
    );
    return '$_temp0';
  }

  @override
  String arrivalTags(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n 个标记',
    );
    return '$_temp0';
  }

  @override
  String listAnd(String first, String last) {
    return '$first和$last';
  }

  @override
  String importCsvCapped(int count, int total, int rows, int columns) {
    return '已导入 $total 行中的 $count 行。表格最多容纳 $rows × $columns。';
  }

  @override
  String get importUntitledNotebook => '无标题笔记本';

  @override
  String get importUnnamedSection => '分区';

  @override
  String get importUnnamedPage => '导入的页面';

  @override
  String get importUnnamedFile => '文件';

  @override
  String get importOneNoteSection => 'OneNote 分区';

  @override
  String get importReadingSection => '正在读取分区…';

  @override
  String importPageOf(int done, int total) {
    return '正在导入第 $done 页，共 $total 页…';
  }

  @override
  String unfinishedStopped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '导入已停止，还有 $count 个页面。',
    );
    return '$_temp0';
  }

  @override
  String get unfinishedStoppedSome => '导入已停止，还有一些页面。';

  @override
  String unfinishedArriving(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '仍在导入：还有 $count 个页面。',
    );
    return '$_temp0';
  }

  @override
  String get unfinishedArrivingSome => '还有一些页面未到。';

  @override
  String get unfinishedFinishNow => '立即完成';

  @override
  String get unfinishedLeave => '不完成';

  @override
  String get graphSignedOut => '你的 Microsoft 登录已过期。请重新登录。';

  @override
  String get graphNoSignInSetUp => '此版本的 Openote 无法登录 Microsoft。';

  @override
  String get graphNoBrowser => '无法打开浏览器进行登录。';

  @override
  String get graphSignInUnfinished => '登录未完成，因此没有导入任何内容。';

  @override
  String get graphSignInMismatch => '该登录不匹配，已被拒绝。';

  @override
  String get graphUnreachable => '无法连接 Microsoft。请检查网络。已导入的页面是安全的。';

  @override
  String get graphUnreadableReply => '无法读取 Microsoft 的回复。';

  @override
  String get graphNotApproved => '你的组织尚未批准 Openote。可能需要管理员允许。';

  @override
  String get graphAppRefused => 'Microsoft 拒绝了此版本的 Openote。这不是你账户的问题。请报告此问题。';

  @override
  String get graphNeedsPermission => 'Openote 需要你的许可才能读取你的笔记本。';

  @override
  String get graphSignInRefused => 'Microsoft 未完成登录。';

  @override
  String get graphBusy => 'Microsoft 繁忙。请稍后重试。';

  @override
  String get graphReadFailed => '无法从 OneNote 读取。';

  @override
  String get graphNotebookRefused => 'Microsoft 不允许 Openote 读取该笔记本。';

  @override
  String get graphNotebookGone => '该笔记本已不在 OneNote 中。';

  @override
  String get graphStopped => '已停止。';

  @override
  String get graphPageFailed => '登录失败';

  @override
  String get graphPageSignedIn => '已登录';

  @override
  String get graphPageClose => '你可以关闭此标签页。';

  @override
  String get graphPageBack => '你可以关闭此标签页并返回 Openote。';

  @override
  String get graphLinkNotUnderstood => '这不是 OneNote 链接。请粘贴完整的链接。';

  @override
  String get graphLinkNotOpenable => 'Microsoft 无法打开该链接。它可能已过期，或你没有访问权限。';

  @override
  String get graphWrongAccountKind => '该链接需要另一种账户。请换一个账户。';

  @override
  String get graphLinkPersonalSoon => '暂不支持个人笔记本的链接。请改用文件。';

  @override
  String get graphLinkNotPublic => '该链接需要登录。请让所有者将其共享给任何拥有链接的人，然后再粘贴一次。';

  @override
  String get graphNoBrowserComponent => '此设备缺少 Openote 打开链接所需的浏览器组件。请改用文件。';

  @override
  String get oneNoteLinkPartHidden => '此笔记本的一部分没有通过链接共享。请让所有者共享全部内容。';

  @override
  String get linkStageOpening => '正在打开链接…';

  @override
  String get linkStageWaiting => '正在等待 Microsoft 显示笔记本…';

  @override
  String get linkStageListing => '正在列出笔记本的文件…';

  @override
  String linkStageDownloading(int done, int total) {
    return '正在下载第 $done 个分区，共 $total 个…';
  }

  @override
  String linkStageReading(int done, int total) {
    return '正在读取第 $done 个分区，共 $total 个…';
  }

  @override
  String linkAmountOf(int done, int total) {
    return '$done / $total MB';
  }

  @override
  String get linkStageSlow => '仍在进行。Microsoft 响应较慢。';

  @override
  String get graphLinkStalled => 'Microsoft 已停止响应。请检查网络连接后重试。';

  @override
  String get linkTryAgain => '重试';

  @override
  String get pictureMissingWhy => '文件中没有这张图片。';

  @override
  String get graphNoBrowserLinux =>
      '链接需要 WebKitGTK。请安装“libwebkit2gtk-4.1-0”（Debian、Ubuntu）或“webkit2gtk4.1”（Fedora），然后重试。';

  @override
  String get oneNoteLinkHint => '在此粘贴链接';

  @override
  String graphMicrosoftSaid(String reason) {
    return 'Microsoft 回复：$reason';
  }

  @override
  String get updateDownloadBroken => '下载未完成或已损坏，因此没有安装任何内容。请检查网络后重试。';

  @override
  String get updateNotVerified =>
      '无法确认此更新来自 Openote，因此没有安装任何内容。请检查网络后重试，或自行下载。';

  @override
  String get updateInstallerFailed => '无法启动安装程序。';

  @override
  String get updateReadMore => '在下载页面阅读更多内容。';

  @override
  String get updateShowMore => '显示更多';

  @override
  String get updateShowLess => '显示更少';

  @override
  String shellSaveProblemTip(String problem) {
    return '$problem 按下查看详情。';
  }

  @override
  String get penTestInstructions => '在框中绘图，让笔悬停并按下笔上的按钮。然后把结果复制到你的报告中。';

  @override
  String get penTestDrawHere => '在此绘图和悬停';

  @override
  String get keyCtrl => 'Ctrl';

  @override
  String get keyShift => 'Shift';

  @override
  String get keyEnter => 'Enter';

  @override
  String get keyEsc => 'Esc';

  @override
  String get keySpace => '空格键';

  @override
  String get keyBackspace => '退格键';

  @override
  String get keyPageUp => 'PgUp';

  @override
  String get keyPageDown => 'PgDn';

  @override
  String get keyHome => 'Home';

  @override
  String get keyEnd => 'End';

  @override
  String get keyMenu => '菜单键';

  @override
  String get keyRightClick => '右键单击';

  @override
  String get kmAnywhere => '任意位置';

  @override
  String get kmWriting => '书写';

  @override
  String get kmPage => '页面';

  @override
  String get kmEquations => '公式';

  @override
  String get kmTables => '表格';

  @override
  String get kmCodeBoxes => '代码框';

  @override
  String get kmBoards => '看板';

  @override
  String get kmPdf => 'PDF 查看器';

  @override
  String get kmFind => '查找';

  @override
  String get kmKeysAfterWord => '输入单词后按 Tab';

  @override
  String get kmKeysJustType => '直接开始输入';

  @override
  String get kmKeysWrap => '选中文本后按 ( \" * …';

  @override
  String kmKeysSymbol(String space) {
    return '反斜杠、名称，然后按$space';
  }

  @override
  String get kmKeysSlash => '/ 后接数字';

  @override
  String kmKeysEqualsSpace(String space) {
    return '= 后按$space';
  }

  @override
  String kmKeysLeaveTable(String esc) {
    return '$esc，或在最后一行按 ↓';
  }

  @override
  String kmKeysAddCard(String enter, String label) {
    return '在“$label”上按 $enter';
  }

  @override
  String get boardAddCard => '添加卡片';

  @override
  String get kmThisList => '此列表';

  @override
  String get kmNextPrevPage => '下一页 / 上一页';

  @override
  String get kmNextPrevSection => '下一个 / 上一个分区';

  @override
  String get kmNewPage => '在此页后新建页面';

  @override
  String get kmNewSubpage => '新建子页面';

  @override
  String get kmSidebar => '隐藏或显示侧边栏';

  @override
  String get kmNewEquation => '新建公式，或把选中的文字变成公式';

  @override
  String get kmNewEquationLine => '在单独一行新建公式';

  @override
  String get kmMoveAround => '在侧边栏、工具栏、页面、面板和弹出窗口之间切换';

  @override
  String kmReview(String review, String enter, String del) {
    return '$review（仅限英语）。↑ 和 ↓ 移动，$enter 接受，$del 忽略';
  }

  @override
  String get kmMenu => '在此处打开菜单，或打开所选框的菜单';

  @override
  String get kmBack => '返回一步';

  @override
  String get kmBoldItalicUnderline => '加粗 / 斜体 / 下划线';

  @override
  String get kmTableOrIndent => '开始表格。在行首则缩进';

  @override
  String get kmItalicLadder => '斜体。再按为加粗，然后两者兼有';

  @override
  String get kmMarkdownLadders => '代码 / 下标，然后删除线 / 上标 / 斜体，然后加粗 / 公式';

  @override
  String get kmSubSuper => '下标 / 上标（H₂O、x²）';

  @override
  String get kmColour => '为选中内容着色。再按一次移除';

  @override
  String get kmCase => '选中内容转为大写。再按一次转为小写';

  @override
  String get menuChangeCase => '切换大小写';

  @override
  String kmTagLine(String tags) {
    return '标记这一行：$tags';
  }

  @override
  String get kmPaste => '粘贴';

  @override
  String get kmUnicode => '在字符与其 U+ 代码之间切换';

  @override
  String get kmWrap => '将它们加在所选内容两侧';

  @override
  String get kmSelectNextBox => '选择下一个 / 上一个框';

  @override
  String get kmSelectNearest => '选择该方向上最近的框';

  @override
  String get kmEditBox => '编辑所选框';

  @override
  String get kmWriteInBox => '在所选框中书写';

  @override
  String kmMoveBox(String shift) {
    return '移动框（加按 $shift 每次 1 像素）';
  }

  @override
  String get kmTools => '选择、文字、钢笔、荧光笔、橡皮擦';

  @override
  String get kmCopyBoxes => '复制 / 剪切 / 粘贴框';

  @override
  String get kmDuplicateBox => '制作此框的副本';

  @override
  String get kmGroup => '组合 / 取消组合';

  @override
  String get kmDelete => '删除所选内容';

  @override
  String get kmRedo => '重做';

  @override
  String get kmPrint => '打印页面';

  @override
  String get kmZoom => '放大 / 缩小';

  @override
  String get kmResetZoom => '重置缩放';

  @override
  String get kmEqStart => '新建公式';

  @override
  String get kmEqFinish => '完成并继续书写';

  @override
  String get kmEqNextEmpty => '下一个 / 上一个空位';

  @override
  String get kmEqLeftRight => '逐步移动，可进入分数和根号';

  @override
  String get kmEqUpDown => '在上下部分或各行之间移动';

  @override
  String get kmEqSymbols => '按名称输入符号，如 \\alpha 或 \\sqrt';

  @override
  String get kmEqFraction => '分数，如 1/2';

  @override
  String get kmEqBecome => '变为 ≤ ≥ ≠ →';

  @override
  String get kmEqSpace => '空格，或结束符号名称';

  @override
  String get kmEqBackspace => '删除前先进入分数或根号内部';

  @override
  String get kmSubSuperShort => '下标 / 上标';

  @override
  String get kmEqClipboard => '以 LaTeX 复制、剪切或粘贴';

  @override
  String get kmNewRow => '新建行';

  @override
  String get kmNewColumn => '新建列';

  @override
  String get kmEqAnswer => '填入答案';

  @override
  String get kmTableTab => '下一个 / 上一个单元格。在最后一个会添加一行';

  @override
  String get kmTableArrows => '在单元格之间移动';

  @override
  String get kmTableEnter => '下方单元格。在最后一行会添加一行';

  @override
  String get kmTableNewLine => '在单元格内换行';

  @override
  String get kmTableLeave => '离开表格';

  @override
  String get kmTableMenu => '插入或删除行或列';

  @override
  String get kmIndent => '缩进';

  @override
  String get kmBoardOpen => '打开看板。再按一次编辑卡片';

  @override
  String get kmBoardArrows => '在卡片和列之间移动';

  @override
  String get kmBoardMove => '移动卡片';

  @override
  String get kmBoardNew => '新建卡片';

  @override
  String get kmBoardDelete => '删除卡片';

  @override
  String get kmBoardLeave => '离开看板';

  @override
  String kmStudyShow(String good) {
    return '显示答案。再按一次为“$good”';
  }

  @override
  String kmStudyGrade(String grades) {
    return '评分：$grades';
  }

  @override
  String get kmStudySave => '保存记忆卡';

  @override
  String get kmPdfPage => '上一页 / 下一页';

  @override
  String get kmFirstLast => '第一页 / 最后一页';

  @override
  String get kmScroll => '滚动';

  @override
  String get kmSelectAllCopy => '全选 / 复制';

  @override
  String get kmFindOpen => '打开查找栏';

  @override
  String get kmFindMatch => '下一个 / 上一个匹配';

  @override
  String get startBlockedTitle => 'Openote 无法保存到此文件夹';

  @override
  String get startBlockedGuarded => 'Windows 安全中心的“受控文件夹访问权限”正在阻止 Openote。';

  @override
  String get startBlockedDenied => 'Openote 无权在此保存。';

  @override
  String get startBlockedFailed => 'Openote 无法在此保存。';

  @override
  String get startNotebooksIn => '你的笔记本位于：';

  @override
  String get startNotesSafe => '你的笔记安全且未被更改。';

  @override
  String get startCopying => '正在复制你的笔记本…';

  @override
  String get startCopyNotebooks => '复制笔记本';

  @override
  String startCopiesTo(String folder) {
    return '复制到 $folder。原件保留。';
  }

  @override
  String get startCopyFailed => '无法复制笔记本。';

  @override
  String get startAllowHere => '或允许 Openote 在此保存';

  @override
  String get startAllowSteps =>
      '1. 打开“Windows 安全中心”，然后打开“病毒和威胁防护”。\n2. 在“勒索软件防护”下，选择“管理勒索软件防护”。\n3. 选择“允许应用通过受控文件夹访问权限”，然后选择“添加允许的应用”，并选择 Openote。\n4. 重新启动 Openote。';

  @override
  String get startFailedTitle => 'Openote 无法启动';

  @override
  String get startFailedBody => '你的笔记未受影响。请报告此问题，并附上下面的详细信息。';

  @override
  String get nbSomeInkLeftOut => '部分手写内容无法读取，已略去。';

  @override
  String get insertPickerFailed => '无法打开文件选择器。';

  @override
  String get insertTableNoRows => '该文件中没有任何行。';

  @override
  String get insertVideoFailed => '无法添加该视频。';

  @override
  String get insertNoOtherPages => '还没有其他页面。';

  @override
  String get insertOpeningPdf => '正在打开 PDF…';

  @override
  String insertImportingPage(int done, int total) {
    return '正在导入第 $done 页，共 $total 页…';
  }

  @override
  String get commonDetails => '详情';

  @override
  String get fileOpenInApp => '用常用应用打开';

  @override
  String get commonSaveCopy => '保存副本';

  @override
  String get pdfOpenToRead => '打开以阅读和复制';

  @override
  String pdfPagesOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 页。打开以阅读和复制。',
    );
    return '$_temp0';
  }

  @override
  String get linkCantOpen => 'Openote 无法打开此链接';

  @override
  String get linkOpenFailed => '无法打开该链接。';

  @override
  String get fileMissing => '文件不见了。';

  @override
  String get fileTooBigToImport => '此文件太大，无法导入。';

  @override
  String get fileNotReadableToImport => '无法读取此文件。';

  @override
  String get fileNoApp => '此设备上没有可以打开此类文件的应用。请改为保存副本。';

  @override
  String get videoNoApp => '此设备上没有可以打开此类文件的应用。';

  @override
  String get fileOpenFailed => '无法打开该文件。';

  @override
  String get fileRunTitle => '要运行此文件吗？';

  @override
  String get fileRunBody => '此文件是一个程序，打开即会运行。只有在你清楚它是什么、来自哪里时才运行。';

  @override
  String get fileSaveCopyInstead => '改为保存副本';

  @override
  String get fileRunIt => '运行';

  @override
  String get copyFailed => '无法保存副本。';

  @override
  String get pdfNotHereYet => '还没到。可能仍在同步。';

  @override
  String get pictureMissing => '图片缺失';

  @override
  String get videoDefaultName => '录像';

  @override
  String get videoClosePlayer => '关闭播放器';

  @override
  String get videoPlayHere => '在此播放';

  @override
  String get videoOpenInPlayer => '用常用播放器打开';

  @override
  String get videoWhyCantPlay => '为什么无法在此播放？';

  @override
  String get videoNoFile => '此视频没有文件';

  @override
  String get videoNotInCopy => '此视频不在这份笔记本副本中';

  @override
  String get videoPlayFailed => '无法播放此视频。';

  @override
  String get videoPlay => '播放';

  @override
  String get videoPause => '暂停';

  @override
  String get videoMute => '静音';

  @override
  String get videoUnmute => '打开声音';

  @override
  String get videoFullScreen => '全屏';

  @override
  String get videoExitFullScreen => '退出全屏';

  @override
  String get videoPosition => '视频进度';

  @override
  String videoPlaysElsewhere(String size) {
    return '$size · 在常用播放器中播放';
  }

  @override
  String get videoNeedsPackage => '在此播放还需要安装一个软件包';

  @override
  String videoLinuxAdvice(String commands) {
    return 'Openote 通过 libmpv 播放视频，但它尚未安装。\n\n$commands\n\n.deb 和 .rpm 安装包会自动安装它。通常只有手动解压 Openote 时才会遇到这种情况。';
  }

  @override
  String get mediaLinkTitle => '添加视频或链接';

  @override
  String get mediaLinkBody => '链接会在浏览器中打开。适用于 YouTube 或其他网站上的视频。';

  @override
  String get mediaLinkNeedsHttp => '请使用以 http 或 https 开头的网址。';

  @override
  String get mediaLinkName => '名称（可选）';

  @override
  String get mediaLinkExample => '第 7 讲：真值表';

  @override
  String get mediaLinkChooseFile => '选择文件';

  @override
  String get mediaLinkAdd => '添加链接';

  @override
  String get mediaCopying => '正在复制到笔记本';

  @override
  String get mediaCopyStopClose => '停止并关闭';

  @override
  String get mediaCopyKeep => '继续复制';

  @override
  String get mediaCopyLeaveBody => '现在关闭会停止复制，并删除已复制的部分。';

  @override
  String get mediaCopyLeaveTitle => '仍在复制视频';

  @override
  String mediaCopyProgress(int percent, String size) {
    return '$size 中的 $percent%';
  }

  @override
  String codeRunTip(String keys) {
    return '运行 ($keys)';
  }

  @override
  String get codeCopy => '复制代码';

  @override
  String get codeClearOutput => '清除输出';

  @override
  String codeShowingFirst(int count) {
    return '显示前 $count 行。';
  }

  @override
  String get codeLanguage => '语言';

  @override
  String get codeOutput => '输出';

  @override
  String get codeError => '错误';

  @override
  String get codeGroupRunsHere => '可在此设备上运行';

  @override
  String get codeGroupCFamily => 'C 系列';

  @override
  String get codeGroupCommon => '常用语言';

  @override
  String get codeGroupWeb => '网页';

  @override
  String get codeGroupMaths => '数学与统计';

  @override
  String get codeGroupHardware => '硬件';

  @override
  String get codeGroupFunctional => '函数式与逻辑';

  @override
  String get codeGroupData => '数据文件';

  @override
  String get codeGroupTerminal => '终端';

  @override
  String get codeGroupPlain => '纯文本';

  @override
  String get codeGroupRecent => '最近';

  @override
  String get codeSearch => '搜索语言';

  @override
  String get codeNoMatch => '没有匹配的语言。';

  @override
  String get codePlainText => '纯文本';

  @override
  String get codePseudocode => '伪代码';

  @override
  String get codeAssembly => '汇编';

  @override
  String get codeRunStartFailed => '无法运行此代码。';

  @override
  String get codeNothingReadable => '代码没有输出任何可读的内容。';

  @override
  String codeStopped(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds 秒后已停止。',
    );
    return '$_temp0';
  }

  @override
  String codeNoRunner(String language) {
    return '$language 无法在此设备上运行。';
  }

  @override
  String get codeSqlUnsafe => 'SQL 无法在此设备上安全运行，因此没有运行。';

  @override
  String get codeDone => '完成。';

  @override
  String get codeDoneNothingPrinted => '完成。没有输出任何内容。';

  @override
  String codeTablesOnPage(String names) {
    return '此页面上的表格：$names';
  }

  @override
  String get codeNoTablesYet => '还没有。请在此页面添加表格。';

  @override
  String get codeCantRun => '此版本的 Openote 无法运行代码。';

  @override
  String codeOutputCut(int size) {
    return '输出在 $size KB 处截断。';
  }

  @override
  String get boardColTodo => '待办';

  @override
  String get boardColDoing => '进行中';

  @override
  String get boardColDone => '已完成';

  @override
  String get boardNewColumn => '新列';

  @override
  String get boardEditCard => '编辑卡片';

  @override
  String get boardDeleteCard => '删除卡片';

  @override
  String get boardAddColumn => '添加一列';

  @override
  String get boardDeleteEmptyColumn => '删除这一空列';

  @override
  String get mathDoorShapes => '结构';

  @override
  String get mathDoorOperators => '运算符';

  @override
  String get mathDoorCompare => '比较';

  @override
  String get mathDoorCalculus => '微积分';

  @override
  String get mathDoorGreek => '希腊字母';

  @override
  String get mathDoorSets => '集合';

  @override
  String get mathDoorFunctions => '函数';

  @override
  String get mathDoorSubjects => '学科';

  @override
  String get mathTipShapes => '指数、根号、括号、矩阵和重音符号';

  @override
  String get mathTipOperators => '正负号、乘、除等';

  @override
  String get mathTipCompare => '等号、不等式和箭头';

  @override
  String get mathTipCalculus => '导数、积分、极限、求和与求积';

  @override
  String get mathTipGreek => '全部希腊字母';

  @override
  String get mathTipSets => '属于、子集、数集和逻辑';

  @override
  String get mathTipFunctions => 'sin、cos、log 等';

  @override
  String get mathTipSubjects => '几何、统计和科学';

  @override
  String get mathCatBuild => '结构';

  @override
  String get mathCatCommon => '常用';

  @override
  String get mathCatSets => '集合与逻辑';

  @override
  String get mathCatStats => '统计';

  @override
  String get mathCatGeometry => '几何';

  @override
  String get mathCatScience => '科学';

  @override
  String get mathSearchHint => '搜索，例如“不等于”或“theta”';

  @override
  String mathSearchFirst(String enter) {
    return '按 $enter 选择第一个结果';
  }

  @override
  String mathNoButton(String more, String writeLatex) {
    return '暂时没有对应的按钮。可以通过 $more ▸ $writeLatex 写任何内容。';
  }

  @override
  String get mathFindSymbol => '按名称查找符号';

  @override
  String get mathWriteLatex => '编写 LaTeX';

  @override
  String get mathWritingLatex => '正在编写 LaTeX。按钮做不到的都可以写在这里。';

  @override
  String get mathBackToButtons => '返回按钮';

  @override
  String get mathLatexHint => 'LaTeX 或普通数学写法，例如 \\sum_(n=1)^oo 1/n^2';

  @override
  String mathTips(String space) {
    return '1/2 生成分数 · \\sqrt \\sum \\theta · 输入 = 再按$space即可计算 · Tab 跳到下一个空位';
  }

  @override
  String get mathButtonsCantShow => '按钮无法显示这个，因此保留为 LaTeX。';

  @override
  String mathButtonsCantShowBit(String bit) {
    return '按钮还无法显示“$bit”，因此保留为 LaTeX。';
  }

  @override
  String get mathGraph => '图像';

  @override
  String get mathGraphTip => '在旁边绘制此公式的图像';

  @override
  String get mathEvaluate => '求值';

  @override
  String get mathEvaluateTip => '在旁边代入数值试算此公式';

  @override
  String get mathDegrees => '角度制。点击切换为弧度制。';

  @override
  String get mathRadians => '弧度制。点击切换为角度制。';

  @override
  String get mathResetView => '重置视图';

  @override
  String get mathAsDecimal => '小数形式';

  @override
  String get mathAsFraction => '分数形式';

  @override
  String get mathWorkAgain => '重新计算';

  @override
  String get mathFigures => '有效数字';

  @override
  String get mathAuto => '自动';

  @override
  String get mathNothingToGraph => '还没有可绘制的内容。';

  @override
  String get mathNothingToWorkOut => '还没有可计算的内容。';

  @override
  String get mathCantWorkOutYet => '这里用到了 Openote 还无法计算的内容。';

  @override
  String get mathOneEquals => '只能使用一个等号。';

  @override
  String get mathVerticalNeedsNumber => '竖直线需要一个数，例如 x = 3。';

  @override
  String get mathXBothSides => '等号两边都有 x，因此无法绘制。';

  @override
  String get mathStartWithY => '以 y = 开头即可绘制。';

  @override
  String get mathVerticalNoValue => '竖直线没有可计算的值。';

  @override
  String get mathCantRead => '无法读取。';

  @override
  String get mathCantWorkOut => '无法计算。';

  @override
  String get mathOneSide => '只使用等号的一边。';

  @override
  String get mathLogBase => '对数的底数必须大于 1。';

  @override
  String get mathFactorial => '阶乘需要 0 或更大的整数。';

  @override
  String get mathOneLetterLeft => '先在左边单独留一个字母，再代入数值。';

  @override
  String get mathTooDeep => '嵌套的括号太多。';

  @override
  String get mathEndsEarly => '结尾不完整。';

  @override
  String mathMissing(String mark) {
    return '缺少 $mark。';
  }

  @override
  String mathUnexpected(String text) {
    return '此处不应出现“$text”。';
  }

  @override
  String mathBadNumber(String text) {
    return '“$text”不是数字。';
  }

  @override
  String mathCommaGroup(String number, String whole, String decimal) {
    return '$number 是 $whole 还是 $decimal？请写出你想要的那个。';
  }

  @override
  String mathNeedsBrackets(String name) {
    return '$name 需要括号，例如 $name(a, b)。';
  }

  @override
  String mathNeedsNumbers(String name, int count) {
    return '$name 需要 $count 个数。';
  }

  @override
  String mathUnknownName(String name) {
    return 'Openote 不认识“$name”。';
  }

  @override
  String get mathEquationGone => '对应的公式已被删除，因此没有可计算的内容。';

  @override
  String get mathNoValue => '无值';

  @override
  String get mathNotInEquation => '不在此公式中';

  @override
  String mathEnterValues(String names) {
    return '请输入 $names';
  }

  @override
  String mathCantShowEnv(String name) {
    return 'Openote 还无法显示“$name”。公式已按原样保存。';
  }

  @override
  String mathUnknownCommand(String command) {
    return 'Openote 还不认识 $command。公式已按原样保存。';
  }

  @override
  String get mathCantShow => 'Openote 还无法显示此公式。公式已按原样保存。';

  @override
  String get mathPasteUnreadable => '无法读取该公式，因此没有更改。它仍在剪贴板中。';

  @override
  String get mathActivateToEdit => '激活以编辑';

  @override
  String get mathEmpty => '空';

  @override
  String get listSep => '、';

  @override
  String get mathEmptyEquation => '空公式。点击以编辑。';

  @override
  String get barStyle => '样式';

  @override
  String get barNormalText => '正文';

  @override
  String get barClearFormatting => '清除格式';

  @override
  String get barSubscript => '下标';

  @override
  String get barSuperscript => '上标';

  @override
  String get barLine => '分隔线';

  @override
  String get drawSize => '粗细';

  @override
  String get mathFind => '查找';

  @override
  String get mathLatex => 'LaTeX';

  @override
  String get mathDegreesName => '角度';

  @override
  String get mathRadiansName => '弧度';

  @override
  String get drawSelect => '选择';

  @override
  String get drawText => '文字';

  @override
  String get drawPen => '钢笔';

  @override
  String get drawHighlighter => '荧光笔';

  @override
  String get drawEraser => '橡皮擦';

  @override
  String get drawLasso => '套索';

  @override
  String get pageSnap => '吸附';

  @override
  String get barTag => '标记';

  @override
  String get drawShapes => '形状';

  @override
  String get drawAutoShapes => '自动形状';

  @override
  String get drawAutoShapesTip => '绘制时自动把形状变规整。关闭时，在形状末尾停住即可。';

  @override
  String get menuMakeShapes => '转换为形状';

  @override
  String get settingsHoldForShape => '停住以变成规整形状';

  @override
  String get settingsHoldForShapeHint => '画一条线、一个方框或圆，并在末尾停住。';

  @override
  String mathSymbolName(String id) {
    String _temp0 = intl.Intl.selectLogic(
      id,
      {
        'frac': '分数',
        'power': '幂',
        'subscript': '下标',
        'subsup': '幂和下标',
        'sqrt': '平方根',
        'nthroot': 'n 次方根',
        'cbrt': '立方根',
        'sum': '求和',
        'int': '积分',
        'iint': '二重积分',
        'oint': '闭合积分',
        'prod': '求积',
        'sumin': '从 i = 1 到 n 求和',
        'suminf': '求和到无穷',
        'prodin': '从 i = 1 到 n 求积',
        'intdx': '定积分（含 dx）',
        'limx0': 'x 趋于 0 的极限',
        'limxinf': 'x 趋于无穷的极限',
        'lim': '极限',
        'ddx': '导数',
        'partial': '偏导数',
        'paren': '自适应括号',
        'abs': '绝对值',
        'floor': '向下取整',
        'ceil': '向上取整',
        'cases': '分段',
        'matrix': '矩阵',
        'determinant': '行列式',
        'binom': '组合数',
        'bar': '上横线',
        'hat': '尖帽',
        'vec': '向量箭头',
        'dot': '点',
        'tilde': '波浪号',
        'prime': '撇号',
        'words': '文字',
        'pm': '正负',
        'times': '乘',
        'div': '除',
        'cdot': '乘',
        'neq': '不等于',
        'approx': '约等于',
        'leq': '小于或等于',
        'geq': '大于或等于',
        'lt': '小于',
        'gt': '大于',
        'percent': '百分号',
        'degree': '度',
        'infty': '无穷',
        'factorial': '阶乘',
        'propto': '正比于',
        'ldots': '等等',
        'equiv': '恒等于',
        'eq': '等于',
        'cong': '全等于',
        'll': '远小于',
        'gg': '远大于',
        'to': '趋于',
        'gets': '左箭头',
        'leftrightarrow': '双向箭头',
        'implies': '推出',
        'impliedby': '由……推出',
        'iff': '当且仅当',
        'mapsto': '映射到',
        'therefore': '所以',
        'because': '因为',
        'in': '属于',
        'notin': '不属于',
        'subset': '真子集',
        'subseteq': '子集',
        'notsubset': '不是子集',
        'cup': '并集',
        'cap': '交集',
        'emptyset': '空集',
        'setminus': '差集',
        'naturals': '自然数',
        'integers': '整数',
        'rationals': '有理数',
        'reals': '实数',
        'complex': '复数',
        'forall': '对所有',
        'exists': '存在',
        'lnot': '非',
        'land': '且',
        'lor': '或',
        'oplus': '异或',
        'mid': '整除',
        'nmid': '不整除',
        'xbar': '样本均值',
        'xhat': '估计值',
        'sim': '服从分布',
        'mu': '均值',
        'sigma_sym': '标准差',
        'variance': '方差',
        'prob': '概率',
        'expect': '期望值',
        'given': '给定',
        'angle': '角',
        'triangle': '三角形',
        'parallel': '平行于',
        'perp': '垂直于',
        'similar': '相似于',
        'congruent': '全等于',
        'rlharp': '可逆反应',
        'Delta_sci': '变化量',
        'rho': '密度',
        'lambda_sci': '波长',
        'hbar': '约化普朗克常数',
        'nabla': '梯度',
        'fn_arcsin': '反正弦',
        'fn_arccos': '反余弦',
        'fn_arctan': '反正切',
        'fn_gcd': '最大公约数',
        'fn_lcm': '最小公倍数',
        'fn_max': '较大值',
        'fn_min': '较小值',
        'fn_nCr': '组合',
        'fn_nPr': '排列',
        'fn_logbase': '以某数为底的对数',
        'fn_etox': 'e 的幂',
        'fn_mod': '余数',
        'fn_dx': '对 x',
        'nless': '不小于',
        'ngtr': '不大于',
        'nleq': '不小于或等于',
        'ngeq': '不大于或等于',
        'nsim': '不相似于',
        'ncong': '不全等于',
        'nequiv': '不恒等于',
        'nparallel': '不平行于',
        'nsubseteq': '不是子集',
        'nsupset': '不包含',
        'nsupseteq': '不包含也不等于',
        'nexists': '不存在',
        'nrightarrow': '不趋于',
        'nimplies': '不能推出',
        'niff': '不等价于',
        'mp': '负正',
        'ast': '星号运算符',
        'circ': '复合',
        'bullet': '圆点',
        'otimes': '张量积',
        'odot': '圆圈点',
        'surd': '根号',
        'partial_sym': '偏',
        'vdots': '竖省略号',
        'cdots': '居中省略号',
        'ddots': '斜省略号',
        'simeq': '渐近等于',
        'doteq': '趋近于极限',
        'models': '模型蕴含',
        'vdash': '推导出',
        'supset': '真包含',
        'supseteq': '包含',
        'subsetneq': '真子集',
        'ni': '包含元素',
        'varnothing': '空集',
        'aleph': '阿列夫',
        'primes': '质数',
        'uparrow': '上箭头',
        'downarrow': '下箭头',
        'longrightarrow': '长箭头',
        'hookrightarrow': '单射到',
        'nearrow': '递增',
        'searrow': '递减',
        'measuredangle': '量角',
        'square_shape': '正方形',
        'diamond': '菱形',
        'rightangle': '直角',
        'propto_sci': '正比于',
        'ell': '长度',
        'Re': '实部',
        'Im': '虚部',
        'mho': '样本空间',
        'binomial': '二项分布',
        'normal': '正态分布',
        'other': '',
      },
    );
    return '$_temp0';
  }

  @override
  String get mergeMenu => '合并到另一个笔记本';

  @override
  String get mergeButton => '合并';

  @override
  String get mergeTitle => '合并笔记本';

  @override
  String get mergeAction => '合并';

  @override
  String get mergeInto => '并入';

  @override
  String get mergeArrange => '排列方式';

  @override
  String get mergeNewNotebook => '一个新笔记本';

  @override
  String get mergeNameHint => '新笔记本的名称';

  @override
  String get mergeAsGroups => '每个作为一个分组';

  @override
  String get mergeAsGroupsLine => '每个笔记本成为一个分组，里面是它的分区。';

  @override
  String get mergeLoose => '作为单独的分区';

  @override
  String get mergeLooseLine => '分区直接放入，排在已有分区之后。';

  @override
  String get mergeIntoThis => '将并入这个笔记本';

  @override
  String get mergeWhyImporting => '请先完成从 OneNote 的导入';

  @override
  String get mergeWhyReadOnly => '由更新版本的 Openote 创建，无法在这里更改';

  @override
  String mergeCounts(int sections, int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      sections,
      locale: localeName,
      other: '$sections 个分区',
    );
    String _temp1 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages 页',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String mergeCloud(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names在云文件夹中。它们的分区也会从你其他设备上的这些笔记本中移走。',
    );
    return '$_temp0';
  }

  @override
  String mergeToBin(int count, String names, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '之后，$names会清空并放入回收站，保留 $days 天。',
    );
    return '$_temp0';
  }

  @override
  String mergeWorkingTitle(String name) {
    return '正在合并到$name';
  }

  @override
  String mergeWorkingLine(int done, int total) {
    return '第 $done 个分区，共 $total 个';
  }

  @override
  String get mergeWorkingNote => '取消会在这个分区之后停止。已移入的内容会保留。';

  @override
  String mergeDoneLeft(String names) {
    return '中途已停止，$names中剩下的内容保持原样。';
  }

  @override
  String mergeDoneProblem(String name) {
    return '无法移动$name，合并在这里停止。它和之后的内容都保持原样。';
  }

  @override
  String get mergeCancelledNothing => '在移动任何内容之前已停止。';

  @override
  String get mergeFailedTitle => '没有合并任何内容';

  @override
  String mergeUnreadable(String notebook, String page) {
    return '$notebook ▸ $page 中有一张图片或一个文件无法读取，所以没有移动任何内容。';
  }

  @override
  String mergeUnreadableHint(String notebook) {
    return '打开那一页查看是哪一个，或者取消勾选$notebook，合并其他笔记本。';
  }

  @override
  String get mergeOpenPage => '打开该页';

  @override
  String mergeNoRoom(String size) {
    return '这台设备上的空间不足，所以没有移动任何内容。合并大约需要 $size 可用空间。';
  }

  @override
  String get mergeCannotMeasure => 'Openote 无法检查这台设备上还剩多少空间，所以没有移动任何内容。';

  @override
  String mergeImportingRefusal(String notebook) {
    return '$notebook仍在从 OneNote 导入，所以没有移动任何内容。';
  }

  @override
  String mergeReadOnlyRefusal(String notebook) {
    return '$notebook由更新版本的 Openote 创建，无法在这里更改，所以没有移动任何内容。';
  }

  @override
  String get oneNoteImport => '导入';

  @override
  String get oneNoteSelectAll => '全选';

  @override
  String get oneNoteClearAll => '取消全选';

  @override
  String get oneNoteBringAs => '导入方式';

  @override
  String get oneNoteSeparate => '分开的笔记本';

  @override
  String get oneNoteSeparateLine => '每个都成为一个 Openote 笔记本，和在 OneNote 中一样。';

  @override
  String get oneNoteAsOne => '一个笔记本';

  @override
  String get oneNoteAsOneLine => '每个都成为一个新笔记本中的分组。';

  @override
  String oneNoteNotMerged(String name) {
    return '$name没有完成，所以没有合并任何内容。已导入的内容暂时在各自的笔记本中。';
  }

  @override
  String oneNoteQueueStopped(String name) {
    return '$name没有完成，所以之后的笔记本没有开始导入。';
  }

  @override
  String get oneNoteMergeFailed => '笔记本已导入，但无法合并。它们暂时是各自独立的笔记本。';

  @override
  String importQueueTitle(int index, int total, String name) {
    return '第 $index 个笔记本，共 $total 个：$name';
  }

  @override
  String mergeToast(String target) {
    return '已合并到$target。';
  }

  @override
  String mergeAlreadyMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 张图片在此之前就已缺失，现在仍然缺失。',
    );
    return '$_temp0';
  }

  @override
  String mergeWouldHide(String notebook) {
    return '$notebook的一部分位于侧边栏无法显示的位置，所以没有移动任何内容。';
  }

  @override
  String get mergeWouldHideAfter => '有一部分会落在侧边栏无法显示的位置，所以合并已撤销。没有任何改变。';

  @override
  String mergeChangedCopy(String page, String notebook) {
    return '$notebook的回收站里有“$page”的较早副本，其中的更改会被这次合并替换，所以没有移动任何内容。';
  }

  @override
  String mergeChangedCopyHint(String notebook) {
    return '打开$notebook的回收站，恢复或删除该副本，然后再次合并。';
  }

  @override
  String navMoveChangedCopy(String name, String notebook) {
    return '$notebook回收站里“$name”的较早副本有更改，所以没有移动。请先在那里恢复或删除该副本。';
  }

  @override
  String get nbmOneNote => 'OneNote';

  @override
  String get nbOneNoteFileType => 'OneNote 笔记本或分区';

  @override
  String get nbmRestoreBackup => '从备份恢复';

  @override
  String get backupPickNotebook => '哪个笔记本？';

  @override
  String get backupNone => '此设备上还没有备份。';

  @override
  String backupRestoreTitle(String name) {
    return '恢复“$name”';
  }

  @override
  String get backupRestoreNote => '它会作为新笔记本恢复，其他内容不变。';

  @override
  String get oneNoteSignInNote => '学校和工作账户通常需要其 IT 部门先允许 Openote。';

  @override
  String get twoVersionsStatus => '选择版本';

  @override
  String get twoVersionsTitle => '选择要保留的内容';

  @override
  String get twoVersionsBody => '两台设备同时更改了这些框，这些更改无法合并。请为每个框选择要保留的内容。';

  @override
  String twoVersionsOnPage(String page) {
    return '在“$page”中';
  }

  @override
  String get twoVersionsKeepBoth => '两者都保留';

  @override
  String get twoVersionsKeepBothLine => '另一个版本会作为第二个框添加在旁边。';

  @override
  String get twoVersionsCurrent => '此版本';

  @override
  String get twoVersionsOther => '另一个版本';

  @override
  String get twoVersionsRemoved => '此版本中已删除。';

  @override
  String get twoVersionsDrawing => '绘图';

  @override
  String get twoVersionsBox => '框';

  @override
  String get twoVersionsKeep => '保留';

  @override
  String get twoVersionsLater => '稍后';

  @override
  String get keptDeletedBox => '已保留在另一台设备上删除的框';

  @override
  String navBinItemKept(String kind) {
    return '$kind · 已保留，因为删除后又有改动';
  }

  @override
  String get serverSettingsTip => '服务器设置';

  @override
  String get serverOtherServer => '其他服务器';

  @override
  String get serverCodeFrom => '这个代码属于哪个服务器？';

  @override
  String get serverProposalsHeading => '等待另一位管理员';

  @override
  String serverProposalBy(String name) {
    return '由 $name 提出';
  }

  @override
  String get serverProposalAgree => '同意';

  @override
  String get serverProposalWithdraw => '撤回';

  @override
  String get serverProposalSent => '正在等待另一位管理员同意。';

  @override
  String get serverHeading => '服务器';

  @override
  String get serverJoinTitle => '用代码或链接加入';

  @override
  String get serverAddress => '服务器地址';

  @override
  String get serverCode => '加入代码';

  @override
  String get serverCodeBadLetters => '代码中不会出现 I、L、O、0 或 1。请再检查一下代码。';

  @override
  String get serverCodeTooLong => '代码共 7 位数字，这里多了。';

  @override
  String serverJoinNamed(String name) {
    return '加入“$name”';
  }

  @override
  String get serverYourName => '你的名字';

  @override
  String get serverOwnNotebookHint => '是你自己的笔记本？请在已有它的设备上选择“添加设备”。';

  @override
  String get serverMemberId => '成员编号';

  @override
  String get serverEmail => '电子邮箱';

  @override
  String serverAskNote(String who, String org) {
    return '将请 $who 批准你加入。这里的笔记保存在 $org 的服务器上。';
  }

  @override
  String serverAskNoteAdmin(String org) {
    return '将请 $org 的人员批准你加入。这里的笔记保存在他们的服务器上。';
  }

  @override
  String serverKeptOn(String org) {
    return '这里的笔记保存在 $org 的服务器上。';
  }

  @override
  String get serverAsk => '申请加入';

  @override
  String get serverJoinButton => '加入';

  @override
  String serverWaitingFor(String who) {
    return '等待 $who';
  }

  @override
  String get serverWaiting => '等待回复';

  @override
  String serverAskedAt(String what, String time) {
    return '已于 $time 申请加入“$what”。';
  }

  @override
  String get serverWaitingBody => '你可以关闭此窗口继续工作。加入后 Openote 会通知你，笔记本会出现在侧边栏中。';

  @override
  String get serverWithdraw => '撤回申请';

  @override
  String serverJoined(String name) {
    return '已加入“$name”';
  }

  @override
  String serverDeclined(String name) {
    return '你加入“$name”的申请被拒绝了。';
  }

  @override
  String serverExpired(String name) {
    return '你加入“$name”的申请已过期。请用代码重新申请。';
  }

  @override
  String get serverErrAddress => '这不是服务器地址。请检查后重试。';

  @override
  String get serverErrCode => '加入代码是 7 位数字。请检查后重试。';

  @override
  String get serverTryAgain => '重试';

  @override
  String get serverErrOffline => 'Openote 无法连接服务器。请检查地址和网络连接。';

  @override
  String get serverErrUnknownCode => '此服务器不认识这个代码。请向给你代码的人确认。';

  @override
  String get serverErrClosed => '这个代码现在无法使用。请索取新的代码。';

  @override
  String get serverErrMemberId => '这个成员编号看起来不对。请检查后重试。';

  @override
  String get serverErrTaken => '已有人用这个成员编号加入。请询问你团队的负责人。';

  @override
  String get serverErrAlready => '此设备已经加入。笔记本在侧边栏中。';

  @override
  String get serverErrNoKeyStore => '此设备无法安全保存登录密钥，因此无法加入。';

  @override
  String get serverErrUpdate => '请更新 Openote 后再加入此服务器。';

  @override
  String get serverErrWrongServer => '此地址现在属于另一个组织，Openote 不会使用它。';

  @override
  String get serverErrBusy => '服务器繁忙。请一分钟后重试。';

  @override
  String get serverErrGeneric => '服务器出了问题。请重试。';

  @override
  String serverOn(String org) {
    return '位于“$org”';
  }

  @override
  String get serverCanView => '可查看';

  @override
  String get serverCanManage => '可编辑和共享';

  @override
  String get shareAlsoManage => '还可以共享、重命名和删除';

  @override
  String get serverCanEdit => '可编辑';

  @override
  String get serverConnecting => '正在连接';

  @override
  String get serverNotConnected => '未连接。更改保存在本地，稍后发送。';

  @override
  String get serverUpdate => '请更新 Openote 以继续同步';

  @override
  String serverNotSending(String why) {
    return '未发送。$why';
  }

  @override
  String get serverWhyTakenOver => '另一份 Openote 正在服务器上使用此设备的位置。';

  @override
  String get serverWhyMovedHere =>
      '此笔记本已从云文件夹移到这里。此设备可以在这里阅读它，而它之前的修改仍留在那个文件夹中。';

  @override
  String get serverWhyOtherId => '此设备自加入以来已发生变化。';

  @override
  String get serverWhyFull => '服务器存储空间已达上限。更改保存在本地。';

  @override
  String serverFileHeld(String page) {
    return '“$page”上的一个文件超出了服务器的可用空间。该文件保留在本设备上，其他内容照常同步。';
  }

  @override
  String get serverWhyNoAccess => '你已无法访问此笔记本。此设备上的内容会保留。';

  @override
  String get serverWhyMoved => '服务器已迁移。请用新代码重新加入。';

  @override
  String get serverWhyNoKey => '此设备上缺少登录密钥。请用代码重新加入。';

  @override
  String get readOnlyViewOnly => '你可以查看此笔记本，但不能更改。';

  @override
  String get readOnlyOther => '此笔记本目前无法更改。';

  @override
  String get serverMoveButton => '移到我的服务器';

  @override
  String serverMoveTitle(String name) {
    return '将“$name”移到你的服务器？';
  }

  @override
  String serverMoveBody(String org) {
    return '它将通过“$org”同步。它也会留在此设备上，不会删除任何内容。';
  }

  @override
  String serverMoveLeaves(String folder) {
    return '在此设备上，它将不再通过 $folder 同步。在那里使用它的其他人，包括你的其他设备，需要你重新共享访问权限。$folder 中的副本保持不变。';
  }

  @override
  String get serverMoveConfirm => '移动';

  @override
  String serverMoved(String name) {
    return '已将“$name”移到你的服务器';
  }

  @override
  String get serverMoveFailed => '笔记本没有移动，此设备上没有任何更改。';

  @override
  String get shareButton => '共享';

  @override
  String shareTitle(String name) {
    return '共享“$name”';
  }

  @override
  String get shareAskEach => '由你逐一放行';

  @override
  String get shareMakeCode => '生成代码';

  @override
  String get shareNewCode => '新代码';

  @override
  String get shareLetInWithoutAsking => '无需询问即可进入';

  @override
  String get shareNewCodeTip => '生成新代码。旧代码将失效';

  @override
  String shareCopyLinkText(String name, String link, String code) {
    return '在 Openote 中加入“$name”：$link 或输入代码 $code。';
  }

  @override
  String get shareCopied => '已复制代码和服务器地址';

  @override
  String get shareLinkCopied => '已复制链接';

  @override
  String get shareWaiting => '等待中';

  @override
  String shareAskedView(String time) {
    return '请求查看 · $time';
  }

  @override
  String shareAskedEdit(String time) {
    return '请求编辑 · $time';
  }

  @override
  String get shareLetIn => '放行';

  @override
  String get shareDecline => '拒绝';

  @override
  String joinAskTitle(String name, String notebook) {
    return '$name 请求加入“$notebook”';
  }

  @override
  String joinAskLetInDone(String name) {
    return '已放行 $name';
  }

  @override
  String get joinAskFailed => '无法连接服务器。请重试，或在“共享”中回复。';

  @override
  String get joinAskNotNow => '暂不';

  @override
  String get sharePeople => '成员';

  @override
  String get shareOwner => '所有者';

  @override
  String get shareRemove => '移除';

  @override
  String get shareAskFirstTitle => '让人加入前先询问？';

  @override
  String shareAskFirstBody(String name) {
    return '任何有代码的人都无需询问即可加入，所以$name可以用它再次加入。如果先询问，代码会更换，由你逐个让人加入。';
  }

  @override
  String get shareAskFirst => '先问我';

  @override
  String get shareStop => '停止共享';

  @override
  String shareStopTitle(String name) {
    return '停止共享“$name”？';
  }

  @override
  String get shareStopBody => '除你之外的所有人将立即失去它，两个代码都会失效。他们设备上已有的内容会保留。';

  @override
  String serverShareAskNote(String who) {
    return '将请求 $who 让你加入。笔记本保存在对方的服务器上。';
  }

  @override
  String get serverShareKeptOn => '笔记本保存在其所有者的服务器上。';

  @override
  String get serverSetupTitle => '设置服务器';

  @override
  String get serverSetupBody => '输入新服务器的地址和它给你的设置代码。';

  @override
  String get serverSetupCode => '设置代码';

  @override
  String get serverSetupAbout => '关于你的服务器';

  @override
  String get serverKindPersonal => '个人';

  @override
  String get serverKindPersonalHint => '你自己的笔记本（在所有设备上），以及你与之共享的人';

  @override
  String get serverKindOrganisation => '组织';

  @override
  String get serverKindOrganisationHint => '团队，以及其中的成员。学校、企业或社团';

  @override
  String get serverSetupAutoUpdate => '自动更新服务器';

  @override
  String get serverSetupName => '服务器名称';

  @override
  String get serverSetupNameHelp => '他人加入时看到的名称';

  @override
  String get serverRecoveryTitle => '你的恢复码';

  @override
  String get serverRecoveryBody =>
      '如果你丢失了所有设备，这个代码是唯一的回来方式。请把它保存在安全的地方，不要放在此设备上。';

  @override
  String get serverRecoverySaved => '我已保存';

  @override
  String get serverSetupFinish => '设置';

  @override
  String serverSetupDone(String name) {
    return '“$name”已就绪';
  }

  @override
  String get serverErrSetupCode => '设置代码不正确。请检查后重试。';

  @override
  String get serverErrAlreadySetUp => '此服务器已设置好。请改用代码加入。';

  @override
  String get settingsServers => '服务器';

  @override
  String get settingsServersHint => '此设备已加入的服务器';

  @override
  String serversJoinedAs(String name) {
    return '以 $name 的身份加入';
  }

  @override
  String get serversAddDevice => '添加设备';

  @override
  String get serversForget => '忘记';

  @override
  String serversForgetTitle(String name) {
    return '在此设备上忘记“$name”？';
  }

  @override
  String get serversForgetBody =>
      '此设备将从该服务器退出。它的笔记本会作为普通笔记本留在此设备上，不会删除任何内容。要再次同步，请用新代码加入。';

  @override
  String serversForgotten(String name) {
    return '已忘记“$name”。它的笔记本仍在这里。';
  }

  @override
  String get serversForgetOld => '忘记旧服务器';

  @override
  String get addDeviceBody =>
      '在新设备上，选择“添加笔记本”，然后选择“用代码或链接加入”，并输入以下内容。它会成为你，拥有你现在能做的一切，包括管理员权限。你创建的笔记本也会一起过来。';

  @override
  String get addDeviceExpiry => '仅可使用一次，15 分钟内有效。';

  @override
  String addDeviceReplaces(String device) {
    return '你的设备数量已达上限，新设备加入时“$device”将被退出。';
  }

  @override
  String serverConnectedTo(String org) {
    return '已连接到“$org”';
  }

  @override
  String serverSyncsWhenOpen(String org) {
    return '打开时与“$org”同步';
  }

  @override
  String get serverReadyOrg => '此设备已作为第一位管理员加入。';

  @override
  String get serverReadyOpen => '打开笔记本';

  @override
  String get serverWhereBody => '服务器会在你书写时让所有设备上的笔记本保持同步，还能让你与他人共享笔记本。只需设置一次。';

  @override
  String get serverWhereCloudflareHint => '你需要一个 Cloudflare 账户';

  @override
  String get serverWhereOwn => '我已有的服务器';

  @override
  String get serverWhereOwnHint => '你有它的地址和设置代码';

  @override
  String get serverWhereNote => '运行服务器的人可以读取其中存储的内容，就像任何共享盘一样。';

  @override
  String get cfConnectTitle => '连接你的 Cloudflare 账户';

  @override
  String get cfKey => 'API 令牌';

  @override
  String cfKeyWorks(String name) {
    return '可用于账户“$name”';
  }

  @override
  String get cfAccount => '账户';

  @override
  String get cfFree => '此服务器适用 Cloudflare 的套餐和限额。在免费套餐下，超过每日限额会让它暂停到第二天。';

  @override
  String get cfWorkingTitle => '正在设置你的服务器';

  @override
  String get cfStepName => '已确认名称可用';

  @override
  String cfStepUpload(String version) {
    return '已上传 Openote Server $version';
  }

  @override
  String get cfStepAddress => '已开启网址';

  @override
  String get cfStepReady => '服务器已响应';

  @override
  String get cfWorkingNote => '大约一分钟。';

  @override
  String get cfTryAgain => '重试';

  @override
  String get cfErrNoAccount => '这个 Cloudflare 登录无法访问任何账户。请退出后用另一个账户登录。';

  @override
  String get cfErrNotReady => '服务器未及时响应。请一分钟后再试。';

  @override
  String get cfErrOffline => 'Openote 无法连接 Cloudflare。请检查网络连接后重试。';

  @override
  String get cfErrRefused => 'Cloudflare 拒绝了这一步。请重试，或在 Cloudflare 中检查账户。';

  @override
  String get teamMaterial => '团队资料';

  @override
  String get teamMyWork => '我的作业';

  @override
  String get teamShared => '共享';

  @override
  String get teamMembers => '成员';

  @override
  String get teamGroups => '小组';

  @override
  String get teamFind => '查找';

  @override
  String teamWaitingFor(String name) {
    return '等待$name';
  }

  @override
  String get teamWaiting => '等待加入';

  @override
  String get teamEnded => '已结束。你仍可以阅读。';

  @override
  String get teamViewOnly => '你可以查看，只有负责人可以修改。';

  @override
  String get teamMenu => '团队菜单';

  @override
  String get teamFoldAll => '全部折叠';

  @override
  String get teamPrevMember => '上一位成员，同一页';

  @override
  String get teamNextMember => '下一位成员，同一页';

  @override
  String teamMemberOf(int n, int total) {
    return '第$n位，共$total位';
  }

  @override
  String get serversEmptyTitle => '还没有服务器';

  @override
  String get serversEmptyBody =>
      '服务器让你的笔记本在所有设备上保持同步，并可共享。你可以设置自己的服务器，或用代码加入一个。';

  @override
  String get serversConnected => '已连接';

  @override
  String get serversWhenOpen => '当它的某个笔记本打开时同步';

  @override
  String get serverReadyJoined => '此设备已加入。';

  @override
  String get serverReadyMoveTitle => '添加笔记本';

  @override
  String get serverReadyMoveBody => '打开某个笔记本的详细信息，然后选择“移到我的服务器”。';

  @override
  String get serverReadyDeviceTitle => '添加另一台设备';

  @override
  String get serverReadyDeviceBody => '另一台设备会得到一个只能用一次的代码。无需批准。';

  @override
  String get serverUpdatesButton => '更新';

  @override
  String get serverUpdatesTitle => '服务器更新';

  @override
  String serverUpdatesVersion(String version) {
    return '此服务器运行的是 $version 版。';
  }

  @override
  String get serverUpdatesUpToDate => '已是最新版本。';

  @override
  String serverUpdatesReady(String version) {
    return '$version 版可以安装了。';
  }

  @override
  String serverUpdatesReleased(String date, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天前',
      one: '昨天',
      zero: '今天',
    );
    return '发布于 $date（$_temp0）';
  }

  @override
  String get serverBackupsHeading => '备份';

  @override
  String get serverBackupsTitle => '服务器备份';

  @override
  String serverBackupNightly(String time) {
    return '每晚 $time';
  }

  @override
  String serverBackupKept(int keep) {
    String _temp0 = intl.Intl.pluralLogic(
      keep,
      locale: localeName,
      other: '保留最近 $keep 晚',
    );
    return '$_temp0';
  }

  @override
  String serverBackupWorked(String when, String size) {
    return '上次备份成功：$when，$size';
  }

  @override
  String serverBackupFailed(String when) {
    return '上次备份未完成（$when）';
  }

  @override
  String get serverBackupNone => '还没有进行过备份';

  @override
  String get serverBackupNow => '立即备份';

  @override
  String get serverBackupKeyTitle => '保存你的备份密钥';

  @override
  String get serverBackupKeyBody =>
      '备份用此密钥加密，因此复制出去的备份文件夹无法单独读取。恢复时需要它。Openote 无法再次显示。';

  @override
  String get serverBackupKeyWarn => '请保存在此服务器以外的地方。没有它就无法恢复备份。';

  @override
  String get serverBackupKeySaved => '我已保存密钥';

  @override
  String get serverBackupKeyRow => '备份密钥';

  @override
  String serverBackupKeySet(String date) {
    return '创建于 $date。恢复时需要';
  }

  @override
  String get serverBackupKeyNone => '备份尚未加密';

  @override
  String get serverBackupKeyMake => '生成密钥';

  @override
  String get serverBackupKeyNew => '生成新密钥';

  @override
  String get serverArchiveHeading => '存档';

  @override
  String get serverArchiveBody => '一个加密文件，包含此服务器上的一切，用于设置新服务器。请在需要之前时常保存一份。';

  @override
  String get serverArchiveSave => '保存存档';

  @override
  String get serverArchiveSaving => '正在保存存档。请保持此窗口打开。';

  @override
  String get serverArchiveSaved => '存档已保存';

  @override
  String get serverArchiveKeyTitle => '保存你的存档密钥';

  @override
  String get serverArchiveKeyBody =>
      '存档用此密钥加密。拥有文件和此密钥的人可以读取其中的一切，没有密钥则无人能读。Openote 无法再次显示。';

  @override
  String get serverArchiveKeyWarn => '请与存档文件分开保存。没有它就无法打开存档。';

  @override
  String get serverRestoreRow => '有来自其他服务器的存档吗？';

  @override
  String get serverRestoreRowBody => '把所有人和所有内容带到此服务器，而不是从空白开始。';

  @override
  String get serverRestoreButton => '恢复';

  @override
  String get serverRestoreTitle => '从存档恢复';

  @override
  String get serverRestoreBody => '此服务器是全新的空服务器，不会替换任何内容。请选择存档文件，并输入保存时显示的密钥。';

  @override
  String get serverRestoreCheckPeople => '在保存此归档之后你移除的人员和设备可能重新获得访问权限。请检查“人员”。';

  @override
  String get serverRestoreChoose => '选择存档';

  @override
  String get serverRestoreKey => '存档密钥';

  @override
  String get serverRestoreWorking => '正在恢复。请保持此窗口打开。';

  @override
  String serverRestoreDone(String name) {
    return '$name 已恢复。大家在已在使用的设备上重新登录。如果此服务器地址已改变，先由管理员用恢复码登录，然后所有人用新代码重新加入。';
  }

  @override
  String get serverArchiveErrKey => '此密钥无法打开该存档。';

  @override
  String get serverArchiveErrDamaged => '此存档已损坏，或来自更新版本的 Openote。请更新此服务器后重试。';

  @override
  String get serverArchiveErrShort => '此存档不完整。请选择完整的文件。';

  @override
  String get serverBackupRestoreTitle => '恢复备份';

  @override
  String get serverBackupRestoreBody =>
      '这会用你选择的备份替换此服务器上的一切：成员、笔记本和文件。之后的更改会从服务器上消失，设备会重新发送各自的副本。现有内容会单独保留在服务器磁盘上，不会被删除。';

  @override
  String get serverBackupRestoreKey => '备份密钥';

  @override
  String serverBackupRestoreType(String name) {
    return '输入 $name 以确认';
  }

  @override
  String get serverBackupRestoreStarted => '正在恢复。服务器稍后会重启，如有需要请重新登录。';

  @override
  String get serverBackupRestoreManual => '备份已准备好。请重启服务器以完成恢复。';

  @override
  String get serverBackupRestoreErrName => '无法使用该备份。请选择另一个。';

  @override
  String get serverBackupRestoreErrKey => '此备份密钥无法打开该备份。';

  @override
  String get serverBackupRunning => '正在备份…';

  @override
  String get serverBackupOpening => '正在打开要恢复的备份。准备好后服务器会重新启动…';

  @override
  String get serverBackupRestoreFailed => '上次恢复没有成功。服务器上没有任何改动。';

  @override
  String get serverBackupBad => '已损坏';

  @override
  String get serverBackupLocked => '已加密';

  @override
  String get serverBackupCheckedTip => '备份完成后已打开并检查。此处不会测试你的备份密钥。';

  @override
  String get serverBackupChecked => '已打开并检查';

  @override
  String get serverBackupCheckFailed => '备份完成后已打开，发现了问题。请立即重新备份。';

  @override
  String get serversChangeAddress => '更改地址';

  @override
  String get serverAddressBody =>
      '服务器迁移后使用。在向新地址发送任何内容之前，Openote 会先检查该地址上是否是同一个组织。尚未发送的内容会留在此设备上，连接后再发送。';

  @override
  String get serverAddressField => '新地址';

  @override
  String get serverAddressRun => '更改';

  @override
  String get serverAddressDone => '已改用新地址';

  @override
  String get serverErrNoServerKey =>
      '此设备尚未获知该服务器的密钥，因此无法确认新地址是同一台服务器。请改用新代码重新加入。';

  @override
  String get serverErrUnknownDevice => '该地址上的服务器不认识此设备。请用新代码重新加入。';

  @override
  String get serverRollbackHeading => '回到过去';

  @override
  String serverRollbackBody(int days) {
    return 'Cloudflare 会保留此服务器 $days 天的历史记录。你可以把一切恢复到较早的时间点。';
  }

  @override
  String serverRollbackLast(String when, String who) {
    return '上次回到 $when，由 $who 操作。';
  }

  @override
  String serverRollbackKept(String until) {
    return '之前的状态会保留到 $until。只有托管账户的设置码和恢复码可以恢复它，在这里登录的人都不行。';
  }

  @override
  String get serverRollbackButton => '回退';

  @override
  String get serverRollbackTitle => '回到较早的时间';

  @override
  String get serverRollbackWarn =>
      '此服务器上的一切，包括成员、设备、笔记本和设置，都会恢复到你选择的时间。之后写入的内容会从服务器移除，设备会重新发送各自的副本。现在的状态会单独保留 30 天，已登录的任何人都无法接触。';

  @override
  String get serverRollbackDay => '日期';

  @override
  String serverRollbackAt(String when) {
    return '回到 $when';
  }

  @override
  String get serverRollbackTime => '时间';

  @override
  String get serverRollbackStarted => '正在回退。服务器稍后会恢复，如有需要请重新登录。';

  @override
  String get serverRollbackErr => '无法使用该时间。请选择另一个。';

  @override
  String get serverArchiveAutoBody => '或者在此设备的文件夹里保存副本，Openote 打开期间大约每天一份。';

  @override
  String get serverArchiveAutoTip =>
      '如果该文件夹由 Google Drive、OneDrive 或 SharePoint 同步，副本也会保存在此设备之外';

  @override
  String serverArchiveAutoOn(String folder) {
    return '大约每天向 $folder 保存一份副本。';
  }

  @override
  String serverArchiveAutoLast(String when) {
    return '上次副本 $when。';
  }

  @override
  String get serverArchiveAutoNone => '尚未保存副本。';

  @override
  String get serverArchiveAutoProblem => '上次尝试没有成功。请检查文件夹是否还在，以及能否连接到服务器。';

  @override
  String get serverArchiveAutoStart => '在文件夹中保存副本';

  @override
  String get serverArchiveAutoStop => '停止';

  @override
  String get serverArchiveAutoKeyBody =>
      '保存在文件夹中的每份副本都用此密钥加密。请把它保存在安全的地方，不要只放在此设备上：没有它就无法打开任何副本。此设备也会保存它，只是为了能制作每份新副本。';

  @override
  String get serverOffsiteBody => '或者让服务器每天把副本发送到别处。';

  @override
  String get serverOffsiteHow => '每份副本都已加密。要恢复，请在设置新服务器时选择它的所有编号页面。';

  @override
  String get serverOffsiteS3Hint => 'Amazon S3、Cloudflare R2、Backblaze B2';

  @override
  String get serverOffsiteDavHint => 'Nextcloud 等';

  @override
  String get serverOffsiteButton => '复制到别处';

  @override
  String get serverOffsiteKindS3 => '兼容 S3';

  @override
  String get serverOffsiteKindDav => 'WebDAV';

  @override
  String get serverOffsiteAddress => '地址';

  @override
  String get serverOffsiteBucket => '存储桶';

  @override
  String get serverOffsiteRegion => '区域（可选）';

  @override
  String get serverOffsiteFolder => '文件夹（可选）';

  @override
  String get serverOffsiteUser => '访问密钥或用户名';

  @override
  String get serverOffsiteSecret => '密钥或密码';

  @override
  String get serverOffsiteSave => '保存并测试';

  @override
  String serverOffsiteWhere(String where) {
    return '正在复制到 $where。';
  }

  @override
  String serverOffsiteFailed(String when) {
    return '$when 的复制没有成功，稍后会再试。';
  }

  @override
  String get serverOffsiteRunning => '正在复制。';

  @override
  String get serverOffsiteNone => '尚未复制任何内容。';

  @override
  String get serverOffsiteNow => '立即复制';

  @override
  String get serverOffsiteKeyBody =>
      '服务器保存的每份副本都用此密钥加密。请把它保存在安全的地方，不要只放在此服务器上：没有它就无法打开任何副本。服务器也会保存它，只是为了给每份副本加密。';

  @override
  String get serverOffsiteErrUrl => '无法使用该地址。它必须以 https 开头，且不能在专用网络上。';

  @override
  String get serverOffsiteErrReach => '未成功。请检查地址和登录信息。';

  @override
  String get serverOffsiteErrField => '请检查信息后重试。';

  @override
  String serverUpdatesInstalling(String version) {
    return '正在安装 $version 版。完成后笔记本会自动重新连接。';
  }

  @override
  String serverUpdatesFailed(String version) {
    return '上次更新未能安装，服务器仍是 $version 版。你可以再试一次。';
  }

  @override
  String get serverUpdatesSetUpAgain =>
      '此服务器是在服务器能自动更新之前设置的。请用同一个 Cloudflare 账户再使用一次“设置服务器”。它的笔记本和人员都会保留。';

  @override
  String get serverUpdatesCannot => '此服务器无法在其运行的位置自行更新。请在那里更新它。';

  @override
  String serverUpdatesInstallTitle(String version) {
    return '将服务器更新到 $version？';
  }

  @override
  String get serverUpdatesInstallBody =>
      '服务器会先备份，然后以新版本重新启动。所有人的笔记本会暂停一下，然后重新连接。如果新版本无法启动，服务器会自动回到当前版本。';

  @override
  String get serverUpdatesAutoOffTitle => '停止自动更新？';

  @override
  String get serverUpdatesAutoOffBody => '之后每个更新都需要你在这里自行安装，包括安全修复。';

  @override
  String get serverUpdatesAutoOff => '关闭';

  @override
  String get serverPage => '服务器页面';

  @override
  String get serverPageTip => '在浏览器中打开服务器自己的网页';

  @override
  String get serverOpenTip => '查看其笔记本和设置';

  @override
  String get serverNotebooksToJoin => '你可以加入的笔记本';

  @override
  String get serverNoNotebooks => '还没有。';

  @override
  String get serverRailAdmins => '管理员专用';

  @override
  String get serverPageAccount => '账户';

  @override
  String get serverSearchNotebooks => '搜索笔记本';

  @override
  String get serverSearchNone => '没有匹配的笔记本。';

  @override
  String get serverAddMenu => '添加';

  @override
  String get serverAdvancedLead => '大多数服务器从不更改的设置。';

  @override
  String get serverDevicesMaxTitle => '每人可用的设备数';

  @override
  String get serverNewTeam => '新建团队';

  @override
  String get serverTeamNameHint => '团队名称';

  @override
  String serverTeamMade(String name) {
    return '已创建“$name”';
  }

  @override
  String get serverTeamJoinCodeHint => '成员用它来申请加入';

  @override
  String get serverNewCollection => '新建合集';

  @override
  String get serverCollectionNameHint => '合集名称';

  @override
  String get serverMoveTo => '移到';

  @override
  String get serverNoCollection => '不在合集中';

  @override
  String get serverCollectionDelete => '删除合集';

  @override
  String get shareFoundBy => '可被发现于';

  @override
  String get shareFoundByAll => '所有人';

  @override
  String get serverOnThisDevice => '在此设备上';

  @override
  String get serverAddToDevice => '添加到此设备';

  @override
  String get serverJoinNow => '加入';

  @override
  String get serverOthersMayAdd => '允许其他人添加自己的笔记本';

  @override
  String get serverOthersMayAddHint => '与你共享笔记本的人也可以在这里保存自己的笔记本。';

  @override
  String serverAddedToDevice(String title) {
    return '“$title”现在在此设备上';
  }

  @override
  String get shareFindHeading => '谁能找到它';

  @override
  String get sharePrivate => '私密';

  @override
  String get sharePrivateHint => '只有拥有代码的人可以加入';

  @override
  String get shareDiscoverable => '可发现';

  @override
  String get shareDiscoverableHint => '此服务器上的所有人都能看到并加入';

  @override
  String get serverSetupUpdatedTitle => '你的服务器已更新';

  @override
  String serverSetupUpdatedBody(String version) {
    return '它现在运行 $version 版。其笔记本、人员和登录都保持不变。';
  }

  @override
  String get serverSetupUpdatedJoin => '要在此设备上使用，请用代码加入。';

  @override
  String nbdRemoveServerBody(String server) {
    return '它仍在“$server”和你的其他设备上。可从“服务器”再次添加到这里。';
  }

  @override
  String nbdRefuseUnsentServer(String server) {
    return '你最近的更改还没有到达“$server”，所以笔记本没有被移除。联网后再试一次。';
  }

  @override
  String get serverRoleAdmin => '管理员';

  @override
  String get serverRoleLead => '负责人';

  @override
  String get serverRoleMember => '成员';

  @override
  String get serverRoleOwner => '所有者';

  @override
  String get serverRoleGuest => '与你共享';

  @override
  String get serverYourDevices => '你的设备';

  @override
  String get serverThisDevice => '此设备';

  @override
  String serverLastSeen(String date) {
    return '上次使用：$date';
  }

  @override
  String get serverSignOut => '退出登录';

  @override
  String get serverSignOutBody => '它将停止与此服务器同步，直到再次用代码加入。服务器上的内容不会被删除。';

  @override
  String serverDevicesUsed(int used, int max) {
    return '已使用 $used/$max 台设备';
  }

  @override
  String serverDevicesEach(int count) {
    return '每人 $count 台';
  }

  @override
  String get serverDevicesMaxTip => '每人可使用的设备数量。调低不会让任何人退出登录。';

  @override
  String get serverAskedStaff => '申请以员工身份加入';

  @override
  String get serverAskedTeam => '申请加入团队';

  @override
  String get serverStaffCode => '员工加入代码';

  @override
  String get serverStaffCodeHint => '用这个代码加入的人需等你放行';

  @override
  String get serverStaffNoCode => '还没有代码';

  @override
  String serverStaffCopyText(String address, String code) {
    return '以员工身份加入我的 Openote 服务器：打开 Openote，选择“添加笔记本”，再选“用代码或链接加入”，然后输入 $address 和 $code。';
  }

  @override
  String serverMakeAdminTitle(String name) {
    return '让 $name 成为管理员？';
  }

  @override
  String get serverMakeAdminBody => '管理员可以让人加入、更改他们的角色，并更改和更新整个服务器。';

  @override
  String serverUnmakeAdminTitle(String name) {
    return '取消 $name 的管理员身份？';
  }

  @override
  String get serverUnmakeAdminBody => '此人将不能再让人加入或更改服务器。其笔记本仍归其所有。';

  @override
  String get serverChangeRole => '更改';

  @override
  String get serverSuspend => '暂停';

  @override
  String get serverResume => '恢复';

  @override
  String get serverSuspended => '已暂停';

  @override
  String serverSuspendTitle(String name) {
    return '暂停 $name？';
  }

  @override
  String get serverSuspendBody => '在你恢复之前，此人无法登录或同步。其任何内容都不会被删除。';

  @override
  String get serverYouOwn => '归你所有';

  @override
  String get serverYouManage => '由你管理';

  @override
  String get shareFindersCan => '找到它的人';

  @override
  String get shareOpenAll => '有代码或找到它的人都能进入';

  @override
  String get shareOpenTip => '打开或关闭也会更换代码';

  @override
  String get serverSetUpAgain => '重新设置';

  @override
  String get serverSetUpAgainTip => '用同一个 Cloudflare 账户装上此应用自带的服务器。笔记本和人员都会保留。';

  @override
  String get cfErrNewer => '此服务器已运行比此应用自带的更新的版本，因此没有做任何更改。请先更新 Openote，再试一次。';

  @override
  String get serverSignInGoogle => '用 Google 登录';

  @override
  String get serverSignInMicrosoft => '用 Microsoft 登录';

  @override
  String get serverSignInTitle => '正在登录';

  @override
  String get serverSignInBody => '请在浏览器中完成登录，然后回到 Openote。';

  @override
  String get serverSignInAgain => '重新打开浏览器';

  @override
  String get serverSignInOffered => '此服务器也允许用账户登录。';

  @override
  String get serverErrSignInRequired => '此服务器要求先用 Google 或 Microsoft 登录。';

  @override
  String get serverSignInWrongDomain => '此服务器不接受该账户。';

  @override
  String get serverSignInNoAccount => '此服务器不认识该账户。请让管理员放你进来。';

  @override
  String get serverSignInNotVerified => '该账户的电子邮件地址尚未验证。';

  @override
  String get serverSignInTaken => '该账户已关联到这里的其他人。';

  @override
  String get serverSignInCancelled => '登录已取消。';

  @override
  String get serverSignInExpired => '登录用时过长。请重试。';

  @override
  String get serverSignInProviderError => 'Google 或 Microsoft 的响应不正确。请重试。';

  @override
  String get serverSignInButton => '账户登录';

  @override
  String get serverSignInButtonTip => '在新设备上用 Google 或 Microsoft 登录';

  @override
  String get serverSignInSettingsTitle => '用 Google 或 Microsoft 登录';

  @override
  String get serverSignInSettingsBody => '在新设备上，人们用账户登录，而不是输入代码。每台设备仍有自己的密钥。';

  @override
  String get serverSignInNotSetUp => '尚未设置。管理员可以将其打开。';

  @override
  String get serverSignInMine => '你的账户';

  @override
  String serverSignInLinked(String email) {
    return '已关联：$email';
  }

  @override
  String get serverSignInNotLinked => '尚未关联。关联后可在其他设备上用它登录。';

  @override
  String get serverSignInLink => '关联我的账户';

  @override
  String get serverSignInUnlink => '取消关联';

  @override
  String get serverSignInTenant => 'Microsoft 目录';

  @override
  String get serverSignInTenantHelp => '你的组织的目录 ID 或域名';

  @override
  String get serverSignInClientId => '客户端 ID';

  @override
  String get serverSignInSecret => '客户端密钥';

  @override
  String get serverSignInSecretSaved => '已保存。留空则保持不变。';

  @override
  String get serverSignInDomains => '允许登录的电子邮件域名';

  @override
  String get serverSignInDomainsHelp =>
      '用逗号分隔，例如 example.org。拥有其中之一的人可以登录并获得账户。';

  @override
  String get serverSignInRequire => '新成员必须用此方式登录';

  @override
  String get serverSignInRequireHint => '仅凭代码不再能让新成员加入。';

  @override
  String get serverSignInRedirect => '请在 Google 或 Microsoft 注册此地址';

  @override
  String get serverSignInSave => '保存';

  @override
  String get serverSignInTurnOff => '关闭';

  @override
  String get serverSignInTurnOffBody =>
      '人们将无法再在新设备上用 Google 或 Microsoft 登录。已关联的账户保持关联。';

  @override
  String get serverSignInCustomOffBody => '所有人在现在使用的设备上保持登录。在新设备上需要管理员提供的代码。';

  @override
  String get hintCapitalsText => 'Openote 会在句首自动大写。';

  @override
  String get hintTurnOff => '关闭';

  @override
  String get serverShareSpace => '每人空间';

  @override
  String get serverShareSpaceTip => '与你共享的每个人可使用的空间。调低不会删除任何内容。';

  @override
  String serverSpaceEach(int gb) {
    return '$gb GB';
  }

  @override
  String get serverErrNeedsApproval => '这需要一位资深管理员同意，已经通知他们。';

  @override
  String get serverApprovalsHeading => '等待中的重要更改';

  @override
  String get serverApprovalNotebookDelete => '删除笔记本';

  @override
  String get serverApprovalSpaceArchive => '归档团队';

  @override
  String get serverApprovalBackupRestore => '恢复备份';

  @override
  String get serverApprovalBackupKey => '更改备份密钥';

  @override
  String get serverApprovalServerExport => '保存整个服务器的副本';

  @override
  String get serverApprovalServerUpdate => '更新服务器';

  @override
  String get serverApprovalUpdatesSettings => '更改自动更新';

  @override
  String get serverApprovalSigninConfig => '更改谁可以用 Google 或 Microsoft 登录';

  @override
  String get serverApprovalSigninOff => '关闭 Google 或 Microsoft 登录';

  @override
  String get serverApprovalLimits => '调低限额';

  @override
  String get serverApprovalOther => '一项重要更改';

  @override
  String get serverApprovalAgreeTrust => '同意并信任';

  @override
  String serverApprovalAgreeTrustTip(String name) {
    return '同意，并且今后不再对 $name 询问';
  }

  @override
  String serverNewAdminUntil(String date) {
    return '新管理员，至 $date。重要更改需等其他管理员同意。';
  }

  @override
  String get serverTrust => '信任';

  @override
  String get serverTrustTip => '不再对这位管理员进行询问';

  @override
  String get serverActivityButton => '活动';

  @override
  String get serverActivityTitle => '活动';

  @override
  String serverActivityIntact(String n) {
    return '日志完整。已检查到第 $n 条。';
  }

  @override
  String get serverActivityCut => '日志比这台设备上次看到时更短或不同。请告知其他管理员。';

  @override
  String get serverActivityChanged => '日志中的一条记录被改动。请告知其他管理员。';

  @override
  String get serverActivitySignature => '日志没有用这个服务器自己的密钥签名。请告知其他管理员。';

  @override
  String get serverActivitySave => '保存日志副本';

  @override
  String get serverActivitySaved => '已保存。';

  @override
  String get serverActivityEmpty => '暂时没有。';

  @override
  String get serverActivityChecking => '正在检查日志';

  @override
  String serverActNotebookCreate(String who, String name) {
    return '$who 创建了笔记本 $name';
  }

  @override
  String serverActNotebookDelete(String who, String name) {
    return '$who 删除了笔记本 $name';
  }

  @override
  String serverActRole(String who) {
    return '$who 更改了某人的角色';
  }

  @override
  String serverActSuspend(String who) {
    return '$who 暂停了某人';
  }

  @override
  String serverActResume(String who) {
    return '$who 让某人重新加入';
  }

  @override
  String serverActJoin(String who) {
    return '$who 让某人加入';
  }

  @override
  String serverActCode(String who) {
    return '$who 生成了一个代码';
  }

  @override
  String serverActDevice(String who) {
    return '$who 让一台设备退出登录';
  }

  @override
  String serverActUpdate(String who) {
    return '$who 更新了服务器';
  }

  @override
  String serverActBackup(String who) {
    return '$who 备份了服务器';
  }

  @override
  String serverActRestore(String who) {
    return '$who 恢复了一个备份';
  }

  @override
  String serverActBackupKey(String who) {
    return '$who 更改了备份密钥';
  }

  @override
  String serverActExport(String who) {
    return '$who 保存了整个服务器的副本';
  }

  @override
  String serverActSignin(String who) {
    return '$who 更改了 Google 或 Microsoft 登录';
  }

  @override
  String serverActRequest(String who, String what) {
    return '$who 请求：$what';
  }

  @override
  String serverActAgreed(String who) {
    return '$who 同意了一项请求';
  }

  @override
  String serverActDeclined(String who) {
    return '$who 拒绝了一项请求';
  }

  @override
  String serverActTrust(String who) {
    return '$who 信任了一位管理员';
  }

  @override
  String serverActSettings(String who) {
    return '$who 更改了一项设置';
  }

  @override
  String serverActSignedOutAll(String who) {
    return '$who 让所有人退出登录';
  }

  @override
  String serverActOther(String who) {
    return '$who 更改了这个服务器上的内容';
  }

  @override
  String get serverActServer => '服务器';

  @override
  String cfErrTaken(String name) {
    return '这个账户里已有一个名为“$name”的内容，它不是 Openote 服务器。Openote 不会改动它。请换一个名称。';
  }

  @override
  String get cfErrNameBad => '只能使用字母、数字和连字符，且不能以连字符开头或结尾。';

  @override
  String cfAddressIs(String address) {
    return '其地址将是 $address';
  }

  @override
  String get cfDifferentToken => '使用另一个令牌';

  @override
  String get serverMoveChoose => '选择要放到哪台服务器上。';

  @override
  String get cfSignIn => '使用 Cloudflare 登录';

  @override
  String get cfSignInBody =>
      '在浏览器中登录 Cloudflare。Openote 会设置服务器。它会在此设备上保持登录，以便日后更新服务器。你可以随时退出登录。';

  @override
  String cfSignInSaid(String said) {
    return 'Cloudflare 的回复：$said';
  }

  @override
  String get signInPageOpen => '打开 Openote';

  @override
  String addrNameTakenTry(String name, String suggestion) {
    return '此账户已在使用“$name”。未做任何更改。请试试 $suggestion。';
  }

  @override
  String get addrTakenNoneFree => '此账户已在使用所有相近的地址。请换一个名称。';

  @override
  String get cfErrNotFoundHere => '该服务器不在此 Cloudflare 账户中。请登录设置它时使用的账户。';

  @override
  String get cfErrNoRightsSignIn =>
      '你的 Cloudflare 登录缺少 Openote 需要的权限。请退出后重新登录。未做任何更改。';

  @override
  String get cfErrSignInEnded => '你的 Cloudflare 登录已过期。请重新登录。';

  @override
  String get cfStepCheckSignIn => '已检查登录和账户';

  @override
  String get serverUpdatesSignIn => '要更新此服务器，请登录 Cloudflare。服务器和此设备上都不会保存任何内容。';

  @override
  String get serverUpdateSignInButton => '使用 Cloudflare 更新';

  @override
  String get cfTokenForgotten =>
      'Openote 不再保存 Cloudflare 令牌。此设备上保存的令牌已被删除。你也可以在 Cloudflare 的“我的个人资料”和“API 令牌”中删除它。';

  @override
  String get navIconAndColour => '图标和颜色';

  @override
  String get navAddDivider => '添加分隔线';

  @override
  String get navDivider => '分隔线';

  @override
  String get navAddLabel => '添加标签';

  @override
  String get settingsSidebarIcons => '侧边栏图标';

  @override
  String get iconOwn => '默认图标';

  @override
  String get iconEmoji => '表情符号';

  @override
  String get iconNoColour => '无颜色';

  @override
  String get iconBook => '书';

  @override
  String get iconSchool => '学校';

  @override
  String get iconScience => '科学';

  @override
  String get iconBiology => '生物';

  @override
  String get iconMaths => '数学';

  @override
  String get iconFunction => '求和';

  @override
  String get iconCode => '代码';

  @override
  String get iconGlobe => '地球';

  @override
  String get iconLaw => '法律';

  @override
  String get iconArt => '艺术';

  @override
  String get iconMusic => '音乐';

  @override
  String get iconFilm => '电影';

  @override
  String get iconSport => '体育';

  @override
  String get iconFood => '美食';

  @override
  String get iconTravel => '旅行';

  @override
  String get iconWork => '工作';

  @override
  String get iconHome => '家';

  @override
  String get iconMoney => '钱';

  @override
  String get iconHeart => '心';

  @override
  String get iconNature => '自然';

  @override
  String get iconIdea => '想法';

  @override
  String get iconStar => '星';

  @override
  String get serverWhereDockerHint => '在你自己的设备上';

  @override
  String get dkTitle => 'Docker';

  @override
  String get dkMissing => 'Docker 负责运行服务器。请安装并打开它，此页面会自动继续。';

  @override
  String get dkLooking => '正在查找 Docker。';

  @override
  String get dkStarting => 'Openote 正在打开 Docker。第一次启动可能需要一分钟。';

  @override
  String get dkLookingLine => '正在查找 Docker';

  @override
  String get dkFoundLine => '已找到 Docker';

  @override
  String get dkRunningLine => 'Docker 已运行';

  @override
  String get dkGet => '获取 Docker';

  @override
  String get dkPickAddress => '选择地址';

  @override
  String get dkAddressName => '名称';

  @override
  String get dkAddressZone => '网址';

  @override
  String get dkNoZones => '此账户还没有网址。请在 Cloudflare 添加一个，然后重新粘贴令牌。';

  @override
  String get dkStepDocker => 'Docker 已运行';

  @override
  String get dkStepDownload => '服务器已下载';

  @override
  String get dkStepServer => '服务器已启动';

  @override
  String get dkStepTunnel => '地址已创建';

  @override
  String get dkStepReady => '已从外部测试';

  @override
  String get dkErrPull => 'Docker 无法下载服务器。请检查此设备是否已联网。';

  @override
  String dkErrTaken(String name) {
    return '$name 已被其他内容使用。未做任何更改。';
  }

  @override
  String get dkErrNotReady => '服务器没有从外部响应。请一分钟后再试。';

  @override
  String get dkErrFiles => 'Openote 无法把服务器保存到此设备上。';

  @override
  String get dkErrOff => 'Docker 已停止。请打开它后重试。';

  @override
  String get dkErrRun => 'Docker 无法启动服务器。';

  @override
  String get dkChangeAddress => '更改地址';

  @override
  String get dkDeviceOn => '只有在此设备开机时，其他人才能连接到它。';

  @override
  String get dkErrNoRights => '你的 Cloudflare 登录无法创建这个地址。请退出后重新登录。';

  @override
  String get insertFlowchart => '流程图';

  @override
  String get flowShape => '形状';

  @override
  String get flowStart => '开始或结束';

  @override
  String get flowStep => '步骤';

  @override
  String get flowDecision => '判断';

  @override
  String get flowInput => '输入或输出';

  @override
  String get flowDocument => '文档';

  @override
  String get flowData => '存储的数据';

  @override
  String get flowSub => '另一个流程图';

  @override
  String get flowJump => '跳转';

  @override
  String get flowRoute => '路径';

  @override
  String get flowRouteElbow => '折线';

  @override
  String get flowRouteStraight => '直线';

  @override
  String get flowRouteCurve => '曲线';

  @override
  String get flowHeads => '箭头';

  @override
  String get flowHeadsEnd => '末端';

  @override
  String get flowHeadsBoth => '两端';

  @override
  String get flowHeadsNone => '无箭头';

  @override
  String get flowLine => '线条';

  @override
  String get flowLineSolid => '实线';

  @override
  String get flowLineDashed => '虚线';

  @override
  String get flowColourNone => '无颜色';

  @override
  String flowAdd(String keys) {
    return '下一个形状（$keys）';
  }

  @override
  String a11yFlowShape(String shape, String text) {
    return '$shape：$text';
  }

  @override
  String a11yFlowArrow(String from, String to) {
    return '从 $from 到 $to 的箭头';
  }

  @override
  String get a11yFlowNothing => '空';

  @override
  String get kmFlowNext => '在该方向添加下一个形状';

  @override
  String get flowYes => '是';

  @override
  String get flowNo => '否';

  @override
  String get serverUnblockJoin => '解除加入限制';

  @override
  String get serverUnblockJoinTip => '让输入错误代码次数过多的人可以再次尝试';

  @override
  String get serverUnblockedJoin => '已解除加入限制';

  @override
  String get serverFinishTitle => '完成服务器设置';

  @override
  String get serverRecoveryFile => 'Openote 恢复码';

  @override
  String get serverCodeMistyped => '这个代码有输入错误。请逐位检查。';

  @override
  String serverErrGuesses(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes 分钟',
    );
    return '输错代码的次数过多。$_temp0后可以再次使用代码加入。';
  }

  @override
  String serverBlockTitle(String server) {
    return '$server 的加入已被阻止';
  }

  @override
  String serverBlockRecoveryTitle(String server) {
    return '有人试图接管 $server';
  }

  @override
  String serverBlockNetwork(int tries, String network) {
    return '有 $tries 个错误的加入代码来自 $network。';
  }

  @override
  String serverBlockHere(int tries, String network) {
    return '有 $tries 个错误的加入代码来自你自己的网络 $network。';
  }

  @override
  String serverBlockAll(int tries) {
    return '有 $tries 个错误的加入代码来自多个网络。';
  }

  @override
  String serverBlockRecovery(int tries, String network) {
    return '有 $tries 个错误的恢复码来自 $network。';
  }

  @override
  String serverBlockUntil(String when, String time) {
    return '$when 开始阻止，$time 结束';
  }

  @override
  String serverBlockOver(String when) {
    return '$when 曾被阻止，现已结束。';
  }

  @override
  String serverBlockOpen(String names) {
    return '以下无需批准即可加入，请检查有谁加入了：$names';
  }

  @override
  String get serverBlockSafe => '未经允许，任何人都无法加入。';

  @override
  String get serverActBlocked => '错误代码过多，加入已被阻止';

  @override
  String get serverActBlockedRecovery => '错误代码过多，恢复已被阻止';

  @override
  String serverActUnblocked(String who) {
    return '$who 解除了加入限制';
  }

  @override
  String serverErrGuessesDevice(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours 小时',
    );
    return '此设备输错代码的次数过多。$_temp0后可以再次使用代码。';
  }

  @override
  String serverBlockDeviceTitle(String server) {
    return '$server 已阻止一台设备';
  }

  @override
  String serverBlockDevice(
      int tries, String device, String network, String person) {
    return '有 $tries 个错误的加入代码来自 $device（$network），登录者：$person。';
  }

  @override
  String serverBlockDeviceUnknown(int tries, String network) {
    return '有 $tries 个错误的加入代码来自 $network 的一台设备。它未在此登录。';
  }

  @override
  String get serverUnblockDevice => '解除设备限制';

  @override
  String get serverUnblockDeviceTip => '让此设备可以再次使用代码';

  @override
  String get serverUnblockedDevice => '已解除设备限制';

  @override
  String get serverActBlockedDevice => '错误代码过多，一台设备已被阻止';

  @override
  String serverActUnblockedDevice(String who) {
    return '$who 解除了一台设备的限制';
  }

  @override
  String serverActMail(String who) {
    return '$who 更改了邮件提醒';
  }

  @override
  String get serverApprovalMailConfig => '更改邮件提醒';

  @override
  String get serverApprovalMailOff => '关闭邮件提醒';

  @override
  String get serverMailButton => '邮件提醒';

  @override
  String get serverMailTip => '有人攻击此服务器时收到邮件';

  @override
  String get serverMailBody => '当服务器阻止错误代码、恢复码被使用，或有人成为管理员时，它会通过你自己的邮箱给你发邮件。';

  @override
  String get serverMailAddress => '发件邮箱';

  @override
  String get serverMailServer => '邮件服务器';

  @override
  String get serverMailUser => '用户名';

  @override
  String get serverMailPassword => '密码';

  @override
  String get serverMailPasswordHint => '请使用邮箱账户中的应用专用密码';

  @override
  String get serverMailPasswordKept => '留空则保持不变';

  @override
  String get serverMailTo => '收件邮箱';

  @override
  String serverMailSent(String to) {
    return '测试邮件已发送至 $to';
  }

  @override
  String serverMailLast(String when) {
    return '上次邮件：$when';
  }

  @override
  String serverMailFailed(String when) {
    return '$when 的邮件未能发送，将会重试。';
  }

  @override
  String get serverMailOff => '关闭';

  @override
  String get serverMailErrRefused => '邮件服务器拒绝了该密码。';

  @override
  String get serverMailErrReach => '无法连接到邮件服务器。';

  @override
  String get serverMailErrInsecure => '该邮件服务器没有安全连接，因此未发送密码。';

  @override
  String get serverMailErrTo => '邮件服务器拒绝了“收件邮箱”中的某个地址。';

  @override
  String get serverMailErrPort => '邮件服务器请使用端口 465、587 或 2525。';

  @override
  String get serverMailErrOld => '请先更新服务器。此版本无法发送邮件。';

  @override
  String get insertDiagram => '图示';

  @override
  String get diagramSearch => '搜索图示';

  @override
  String get diagramNoMatch => '没有匹配的图示。';

  @override
  String get diagramGroupShapes => '形状和箭头';

  @override
  String get diagramGroupComputing => '计算机';

  @override
  String get diagramGroupScience => '科学与数学';

  @override
  String get diagramMindMap => '思维导图';

  @override
  String get diagramMindMapWords => '脑图, 头脑风暴, 想法, 主题';

  @override
  String get diagramOrgChart => '组织结构图';

  @override
  String get diagramOrgChartWords => '组织, 层级, 团队, 树';

  @override
  String get diagramDecisionTree => '决策树';

  @override
  String get diagramDecisionTreeWords => '选择, 选项, 概率, 分支';

  @override
  String get diagramConceptMap => '概念图';

  @override
  String get diagramConceptMapWords => '想法, 关系, 联系';

  @override
  String get diagramFamilyTree => '家谱';

  @override
  String get diagramFamilyTreeWords => '家族, 族谱, 祖先, 父母';

  @override
  String get diagramCycle => '循环图';

  @override
  String get diagramCycleWords => '循环, 圆环, 水循环';

  @override
  String get diagramDatabase => '数据库';

  @override
  String get diagramDatabaseWords => 'ER图, ERD, 实体关系, SQL, 表, 模式';

  @override
  String get diagramClasses => '类图';

  @override
  String get diagramClassesWords => 'UML, 类, 对象, 继承';

  @override
  String get diagramState => '状态图';

  @override
  String get diagramStateWords => '状态机, UML, 自动机, 转换';

  @override
  String get diagramNetwork => '网络图';

  @override
  String get diagramNetworkWords => '服务器, 路由器, 互联网, 拓扑';

  @override
  String get diagramFoodWeb => '食物网';

  @override
  String get diagramFoodWebWords => '食物链, 生态系统, 生物, 动物';

  @override
  String get diagramFlowchartWords => '步骤, 算法, 过程, 流程, 程序';

  @override
  String get flowEllipse => '椭圆';

  @override
  String get flowEntity => '带标题的列表';

  @override
  String get flowHeadsMany => '一对多';

  @override
  String get flowTidy => '整理';

  @override
  String get flowStepThrough => '逐步查看';

  @override
  String get flowWalkAgain => '重新开始';

  @override
  String get diagramGroupCharts => '数据图';

  @override
  String get chartBar => '柱状图';

  @override
  String get chartBarWords => '条形图, 柱形图, 比较';

  @override
  String get chartLine => '折线图';

  @override
  String get chartLineWords => '线图, 趋势, 时间';

  @override
  String get chartPie => '饼图';

  @override
  String get chartPieWords => '圆饼图, 百分比, 占比';

  @override
  String get chartScatter => '散点图';

  @override
  String get chartScatterWords => '散布图, 相关, 回归, 拟合';

  @override
  String get chartStacked => '堆积图';

  @override
  String get chartStackedWords => '堆叠, 总计, 部分';

  @override
  String get chartArea => '面积图';

  @override
  String get chartAreaWords => '区域图, 时间';

  @override
  String get chartHistogram => '直方图';

  @override
  String get chartHistogramWords => '频率, 分布, 统计';

  @override
  String get chartBox => '箱线图';

  @override
  String get chartBoxWords => '盒须图, 中位数, 四分位, 统计';

  @override
  String get chartRadar => '雷达图';

  @override
  String get chartRadarWords => '蛛网图, 技能, 比较';

  @override
  String get chartHeatmap => '热力图';

  @override
  String get chartHeatmapWords => '网格, 矩阵, 强度';

  @override
  String get chartTreemap => '矩形树图';

  @override
  String get chartTreemapWords => '树图, 方块, 占比, 预算';

  @override
  String get chartSankey => '桑基图';

  @override
  String get chartSankeyWords => '流量, 能量, 资金, 去向';

  @override
  String get chartPyramid => '金字塔图';

  @override
  String get chartPyramidWords => '三角, 层级, 生态';

  @override
  String get chartFunnel => '漏斗图';

  @override
  String get chartFunnelWords => '阶段, 转化, 销售';

  @override
  String chartSeries(String n) {
    return '系列 $n';
  }

  @override
  String get chartKind => '图表类型';

  @override
  String get chartNumbers => '数据';

  @override
  String get chartTitle => '标题';

  @override
  String get chartGoToTable => '转到表格';

  @override
  String get chartUnlink => '与表格分离';

  @override
  String get chartNothing => '还没有数据';

  @override
  String a11yChart(String kind, String data) {
    return '$kind：$data';
  }

  @override
  String get flowWords => '文字';

  @override
  String get flowFrame => '框架';

  @override
  String get diagramNotRead => '此 Mermaid 文本中有无法读取的内容。';

  @override
  String get serverOffsiteKindGoogle => 'Google Drive';

  @override
  String get serverOffsiteKindOneDrive => 'OneDrive';

  @override
  String get serverOffsiteDriveHint => '服务器只能访问它自己放在那里的副本';

  @override
  String get serverOffsiteSignIn => '登录';

  @override
  String get serverOffsiteSignInAgain => '重新登录';

  @override
  String serverOffsiteCodeHow(String site) {
    return '在任意设备上打开 $site，输入此代码。';
  }

  @override
  String get serverOffsiteOpenPage => '打开页面';

  @override
  String get serverOffsiteWaiting => '正在等待登录…';

  @override
  String get serverOffsiteErrDeclined => '登录没有完成，请重试。';

  @override
  String get serverOffsiteErrFull => '那里没有空间存放副本了。请腾出空间后再复制。';

  @override
  String get serverOffsiteErrSignIn => '服务器在那里的登录已失效，没有在复制。';

  @override
  String get serverOffsiteTrying => '复制中断了，会自动继续。';

  @override
  String get serverRollbackRunning => '正在恢复，可能需要几分钟。';

  @override
  String get serverRollbackBack => '此后移除的成员和设备会重新获得访问权限，请在恢复后检查。';

  @override
  String serverActRollback(String who) {
    return '$who 将服务器恢复到了较早的时间';
  }

  @override
  String get serverActRollbackFailed => '恢复到较早的时间没有成功';

  @override
  String get serverActRollbackKept => '此后已结束的访问权限仍保持关闭';

  @override
  String get serverErrNoAdminThen => '当时的管理员现在都无法登录。请改用恢复码。';

  @override
  String get serverErrPutAside => '该时间早于上一次恢复，现在无法使用。请先撤销上一次回退，或在服务器上使用恢复命令。';

  @override
  String serverActOffsite(String who) {
    return '$who 更改了服务器的复制位置';
  }

  @override
  String get serverActOffsiteFailed => '一次复制到别处没有成功';

  @override
  String get serverApprovalOffsiteOff => '停止复制到别处';

  @override
  String get flowLineThick => '粗线';

  @override
  String get flowLineDotted => '点线';

  @override
  String get flowHeadsOne => '一对一';

  @override
  String get kmFlowLook => '更改形状、线条或颜色';

  @override
  String get kmFlowGo => '转到下一个形状或箭头';

  @override
  String get kmFlowWords => '进入文字';

  @override
  String get kmFlowBack => '移除空的新形状';

  @override
  String get kmFlowJoin => '与已有形状连接';

  @override
  String get flowMakeCards => '制作记忆卡';

  @override
  String get flowNoCards => '移除记忆卡';

  @override
  String get diagramGroupPlans => '计划';

  @override
  String get diagramGroupComparing => '比较';

  @override
  String get diagramProcess => '流程泳道';

  @override
  String get diagramProcessWords => '泳道图, 业务流程, 分工, BPMN';

  @override
  String get diagramTimeline => '时间线';

  @override
  String get diagramTimelineWords => '历史, 事件, 日期, 年表';

  @override
  String get chartGantt => '甘特图';

  @override
  String get chartGanttWords => '项目计划, 进度, 任务, 截止日期';

  @override
  String get diagramCriticalPath => '关键路径';

  @override
  String get diagramCriticalPathWords => 'CPM, PERT, 网络计划, 依赖, 最长路径';

  @override
  String get diagramJourney => '旅程图';

  @override
  String get diagramJourneyWords => '用户旅程, 客户体验, 心情, 感受';

  @override
  String get diagramVenn => '韦恩图';

  @override
  String get diagramVennWords => '集合, 重叠, 圆, 共同点, 并集, 交集';

  @override
  String get diagramQuadrant => '四象限';

  @override
  String get diagramQuadrantWords => '矩阵, 紧急重要, 优先级, 投入产出';

  @override
  String get diagramSwot => 'SWOT';

  @override
  String get diagramSwotWords => '优势, 劣势, 机会, 威胁, 分析';

  @override
  String get swotStrengths => '优势';

  @override
  String get swotWeaknesses => '劣势';

  @override
  String get swotOpportunities => '机会';

  @override
  String get swotThreats => '威胁';

  @override
  String get diagramFishbone => '鱼骨图';

  @override
  String get diagramFishboneWords => '石川图, 因果图, 根本原因, 问题';

  @override
  String get diagramSequence => '时序图';

  @override
  String get diagramSequenceWords => 'UML, 消息, 生命线, 协议, 调用';

  @override
  String get diagramSystem => '系统';

  @override
  String get diagramSystemWords => '架构图, C4, 组件, 服务, 云';

  @override
  String get diagramLogicGates => '逻辑门';

  @override
  String get diagramLogicGatesWords => '与门, 或门, 非门, 数字电路, 布尔';

  @override
  String get diagramGit => 'Git';

  @override
  String get diagramGitWords => '分支, 提交, 合并, 版本控制';

  @override
  String get diagramCircuit => '电路';

  @override
  String get diagramCircuitWords => '电阻, 电池, 灯泡, 开关, 物理';

  @override
  String get diagramForces => '受力图';

  @override
  String get diagramForcesWords => '隔离体图, 物理, 重力, 摩擦, 矢量';

  @override
  String get diagramRays => '光路图';

  @override
  String get diagramRaysWords => '光, 透镜, 光学, 焦点, 成像, 物理';

  @override
  String get diagramEnergyLevels => '能级图';

  @override
  String get diagramEnergyLevelsWords => '电子, 原子, 光子, 发射, 光谱, 化学';

  @override
  String get diagramPedigree => '系谱图';

  @override
  String get diagramPedigreeWords => '遗传, 性状, 生物, 世代';

  @override
  String get diagramPunnett => '庞氏表';

  @override
  String get diagramPunnettWords => '棋盘法, 等位基因, 杂交, 显性, 隐性, 生物';

  @override
  String get diagramNumberLine => '数轴';

  @override
  String get diagramNumberLineWords => '数学, 不等式, 区间, 整数';

  @override
  String get flowRun => '运行';

  @override
  String get flowRunOn => '运行到最后';

  @override
  String get flowCodeToPage => '添加到页面';

  @override
  String flowNoValue(String name) {
    return '$name 还没有值';
  }

  @override
  String get flowCantWork => '无法计算';

  @override
  String flowStillGoing(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString 步后仍在运行';
  }

  @override
  String get serverCodeOpenFile => '打开已保存的文件';

  @override
  String get serverCodeFileNone => '该文件中没有代码。';

  @override
  String get serverBackupKeyFile => 'Openote 备份密钥';

  @override
  String get deviceBrowser => '浏览器';

  @override
  String get barPenThinner => '更细';

  @override
  String get barPenThicker => '更粗';

  @override
  String addDeviceAccount(String signIn) {
    return '或者，在你的账户关联后，在那里选择“$signIn”，不必输入代码。';
  }

  @override
  String get deviceMineOther => '你的另一台设备';

  @override
  String viewerAskTitle(String what) {
    return '申请查看“$what”';
  }

  @override
  String get viewerYourName => '你的名字';

  @override
  String viewerAsk(String owner) {
    return '询问 $owner';
  }

  @override
  String get viewerAskOwner => '所有者';

  @override
  String viewerWaitingTitle(String owner) {
    return '正在等待 $owner';
  }

  @override
  String get viewerWaitingBody => '已通知所有者。获准后，此页面会自动打开笔记本。';

  @override
  String get viewerDeclined => '你没有获准进入。';

  @override
  String get viewerClosed => '此链接无法在网页上打开。请询问所有者，或在 Openote 中打开。';

  @override
  String get viewerOffline => '无法连接到服务器。请检查网络后重试。';

  @override
  String get viewerTryAgain => '重试';

  @override
  String get shareWebTitle => '也可在网页浏览器中打开';

  @override
  String get shareWebOn => '获准的人可以在浏览器中阅读，但不能修改。';

  @override
  String get shareWebOff => '已关闭。只有 Openote 应用能打开。';

  @override
  String get viewerRemember => '记住此浏览器';

  @override
  String get viewerRememberHint => '在共用的电脑上请不要勾选。';

  @override
  String get viewerNothing => '目前没有为你在网页上开放任何内容。请询问所有者。';

  @override
  String get viewerSignInTitle => '登录以阅读你的笔记本';

  @override
  String get serverDevicesSelfAdd => '允许成员添加自己的设备';

  @override
  String get serverDevicesSelfAddHint => '关闭后，只有管理员能让某人在新设备上登录。';

  @override
  String get serverTogetherTitle => '成员如何协作？';

  @override
  String get serverApart => '各自独立';

  @override
  String get serverApartHint => '成员只看到自己的作品，负责人可看到所有人的';

  @override
  String get serverTogether => '共同协作';

  @override
  String get serverTogetherHint => '成员可以看到彼此的作品，并可分享链接';

  @override
  String get addrErrBad => '请使用字母、数字和连字符，各部分之间用点分隔。最多四个部分。';

  @override
  String get addrDeepTunnel =>
      'Cloudflare 的免费证书只覆盖域名前的一个部分，例如 notes.example.com。更多部分需要 Cloudflare 的付费证书。请只用一个部分，或先设置该证书。';

  @override
  String get addrNoDomains => '要使用你自己的域名，请用“打开 Cloudflare”重新创建令牌，让它能看到你的域名。';

  @override
  String addrTakenTry(String address) {
    return '此账户中已有内容使用该地址。没有更改任何内容。请试试 $address。';
  }

  @override
  String get addDeviceHow => '在新设备上，选择“添加笔记本”，然后选择“用代码或链接加入”，并输入以下内容。';

  @override
  String get addDeviceOnlyYours => '仅用于你自己的设备。切勿念给或发给任何人。';

  @override
  String get addDeviceWaiting => '正在等待设备';

  @override
  String get addDeviceGone => '该代码已失效。它已过期，或被输错三次。';

  @override
  String get addDeviceIsYours => '这是你的设备吗？';

  @override
  String addDeviceActs(String server) {
    return '它将在“$server”上以你的身份操作。';
  }

  @override
  String addDeviceActsAdmin(String server) {
    return '它将在“$server”上以你的身份操作，包括管理员权限。';
  }

  @override
  String get addDeviceAsked => '有人向你要过代码吗？请选择“不是我的”。';

  @override
  String get addDeviceMine => '是我的';

  @override
  String get addDeviceNotMine => '不是我的';

  @override
  String addDeviceDone(String device) {
    return '“$device”已是你的设备';
  }

  @override
  String addDeviceDoneBody(String server) {
    return '你在“$server”上的笔记本正在传到该设备。';
  }

  @override
  String get addDeviceOthers => '将它添加到你的其他服务器';

  @override
  String get addDeviceOffered => '在该设备上打开 Openote 后即会加入';

  @override
  String joinAreYou(String name) {
    return '你是 $name 吗？';
  }

  @override
  String joinPersonsDevice(String name) {
    return '$name 的设备';
  }

  @override
  String joinActsAs(String name, String server) {
    return '此设备将在“$server”上以 $name 的身份操作，并拥有 $name 在那里的所有笔记本。';
  }

  @override
  String get joinSomeoneElses => '想要别人的笔记本？请对方共享给你。';

  @override
  String joinIAm(String name) {
    return '我是 $name';
  }

  @override
  String joinWaitTitle(String device) {
    return '等待“$device”';
  }

  @override
  String joinWaitBody(String device) {
    return '请在“$device”上选择“是我的”。';
  }

  @override
  String joinNotYours(String device) {
    return '“$device”没有同意。请在那里获取新代码后重试。';
  }

  @override
  String get serverErrWrongCode => '该代码无效。请在你的另一台设备上核对后重试。';

  @override
  String get serverErrSignedIn => '此设备已以其他人的身份加入该服务器。';

  @override
  String get serverErrDevicesOff => '此服务器已关闭添加设备。请联系管理员。';

  @override
  String get serverCodeShort => '还差一个字符。如果代码形如 ABCD-EFGH，请连同短横一起输入。';

  @override
  String get yourDevicesHint => '添加设备，或移除不再使用的设备';

  @override
  String yourDevicesAddedBy(String device) {
    return '由 $device 添加';
  }

  @override
  String get yourDevicesEmpty => '你的设备通过服务器共享笔记本。先设置或加入一个服务器，然后在这里添加其他设备。';

  @override
  String get yourDevicesAlso => '你的其他设备还在';

  @override
  String yourDevicesOn(String devices) {
    return '在 $devices 上';
  }

  @override
  String yourDevicesAllow(String devices) {
    return '在 $devices 上打开 Openote 并选择“允许”';
  }

  @override
  String get yourDevicesJoining => '正在加入';

  @override
  String get yourDevicesRefused => '你的另一台设备选择了“暂不”';

  @override
  String get yourDevicesNotThere => '你的另一台设备已不在该服务器上';

  @override
  String get yourDevicesOff => '那里已关闭添加设备。请联系管理员';

  @override
  String get yourDevicesSignedOut => '此设备已被退出。请先用代码重新添加';

  @override
  String get yourDevicesFailed => '无法加入';

  @override
  String yourDevicesElse(String name) {
    return '此设备在该服务器上的身份是 $name，与你的另一台设备不同';
  }

  @override
  String get yourDevicesRemove => '移除设备';

  @override
  String yourDevicesAddTo(String server) {
    return '添加到“$server”';
  }

  @override
  String yourDevicesSignOut(String server) {
    return '退出“$server”';
  }

  @override
  String yourDevicesSignOutTitle(String device, String server) {
    return '让“$device”退出“$server”？';
  }

  @override
  String yourDevicesMenu(String device) {
    return '“$device”的更多选项';
  }

  @override
  String yourDevicesRemoveTitle(String device) {
    return '移除“$device”？';
  }

  @override
  String yourDevicesRemoveBody(String servers) {
    return '它将从 $servers 退出，并且不能再以你的身份加入其他服务器。';
  }

  @override
  String get yourDevicesRemoveNotes => '已在该设备上的笔记会留在上面。如果设备被盗，请更改你在上面用过的密码。';

  @override
  String yourDevicesRemoveAlso(String device) {
    return '同时移除由它添加的“$device”';
  }

  @override
  String yourDevicesRemoved(String device) {
    return '已移除“$device”';
  }

  @override
  String get yourDevicesOut => '已退出';

  @override
  String get yourDevicesAway => '无法连接。Openote 会继续尝试';

  @override
  String get yourDevicesNotHere => '此设备不在该服务器上。请让其管理员退出另一台设备';

  @override
  String get yourDevicesHide => '对我的其他设备隐藏';

  @override
  String get yourDevicesHideHint => '打开后，它们不会得知你在此服务器上。';

  @override
  String ownAskTitle(String device, String server) {
    return '允许“$device”加入“$server”？';
  }

  @override
  String ownAskBody(String name) {
    return '你的设备。它将以你的身份（$name）加入。';
  }

  @override
  String ownAskReplaces(String device) {
    return '你在那里的设备数量已达上限，“$device”将被退出。如果可以，请再次选择“允许”。';
  }

  @override
  String ownAskAway(String servers) {
    return 'Openote 需要先向 $servers 确认，但现在无法连接。请稍后再试。';
  }

  @override
  String get ownAllow => '允许';

  @override
  String ownOfferTitle(String devices, String server) {
    return '$devices 也在“$server”上';
  }

  @override
  String get ownOfferBody => '也在此设备上加入吗？';

  @override
  String ownAddedTitle(String device) {
    return '“$device”已添加到你的设备';
  }

  @override
  String get ownAddedBody => '如果不是你操作的，请选择“不是我的”。';

  @override
  String ownJoinedTitle(String server) {
    return '此设备已加入“$server”';
  }

  @override
  String deviceLineYours(String a, String b) {
    return '“$a”和“$b”都是你的';
  }

  @override
  String deviceLineAsking(String a, String b) {
    return '“$a”和“$b”，尚未都属于你';
  }

  @override
  String get yourDevice => '你的设备';

  @override
  String get handoutSectionName => '收到的资料';

  @override
  String get navMenuHandOut => '分发';

  @override
  String get handoutTitle => '分发此页面';

  @override
  String get handoutWho => '谁会收到副本';

  @override
  String get handoutEveryone => '团队所有成员';

  @override
  String get handoutChosen => '选定的成员';

  @override
  String get handoutHandIn => '成员可以提交';

  @override
  String get handoutLock => '提交后锁定副本';

  @override
  String get handoutDone => '已分发。每位成员的设备会收取自己的副本。';

  @override
  String get navMenuHandIn => '提交';

  @override
  String get handoutsHeading => '已分发';

  @override
  String get handoutStateWaiting => '等待其设备';

  @override
  String get handoutStateNotStarted => '未开始';

  @override
  String get handoutStateWorking => '进行中';

  @override
  String get handoutStateHandedIn => '已提交';

  @override
  String get handoutStateChanged => '提交后已修改';

  @override
  String get handoutStateReturned => '已退回';

  @override
  String get handoutReturn => '退回';

  @override
  String get handoutUpdateCopies => '更新副本';

  @override
  String get handoutStop => '停止分发';

  @override
  String get handoutUpdateNote => '只有尚未开始的成员会收到新版本。';

  @override
  String handoutProgress(int done, int total) {
    return '$total 人中 $done 人已提交';
  }

  @override
  String get serverSignInOrgs => '通过登录加入的组织';

  @override
  String get serverSignInOrgsHelp => '这些组织的成员用 Microsoft 登录后，会立即作为成员加入。';

  @override
  String get serverSignInOrgsAdd => '添加我的组织';

  @override
  String get viewerOpenApp => '在 Openote 中打开';

  @override
  String get viewerGetApp => '下载 Openote';

  @override
  String get serverNoViewer => '此服务器暂时还不能在浏览器中显示笔记本。';

  @override
  String get serverAddViewer => '添加网页查看器';

  @override
  String get serverAddViewerTip =>
      '使用同一个 Cloudflare 账户把网页查看器放到此服务器上。笔记本和人员都会保留。';

  @override
  String get handoutReview => '查看';

  @override
  String get handoutAfterHandIn => '提交后所做';

  @override
  String get handoutNotOnDevice => '此副本尚未在本设备上。';

  @override
  String get handoutNothingLater => '提交后没有新增或修改任何内容。';

  @override
  String get handoutAdded => '新增';

  @override
  String get handoutEdited => '已改';

  @override
  String get handoutShowOnPage => '在页面上显示';

  @override
  String serverWaitingStrip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 人等待加入',
    );
    return '$_temp0';
  }

  @override
  String get serverWaitingOpen => '查看';

  @override
  String get handoutLateMark => '提交后';

  @override
  String get handoutEditedLate => '提交后已编辑';

  @override
  String get handoutWasLabel => '已提交';

  @override
  String get handoutNowLabel => '现在';

  @override
  String get handoutNowGone => '页面上已没有';

  @override
  String get serverSignInOrganisation => '使用你的组织登录';

  @override
  String get serverSignInCustomTitle => '你的组织自己的登录';

  @override
  String get serverSignInCustomHint => '适用于 Okta、Keycloak、大学等';

  @override
  String get serverSignInCustomHelp =>
      '适用于 Okta、Keycloak、大学或任何其他 OpenID Connect 登录。负责人需在那里将 Openote 注册为使用 PKCE 的公共客户端，重定向地址为 http://localhost（任意端口）。下列域名的人登录后会立即以成员身份加入。';

  @override
  String get serverSignInIssuer => '登录地址';

  @override
  String get serverSignInCustomClient => '为 Openote 注册的客户端 ID';

  @override
  String get serverSignInCustomDomains => '可加入的邮箱域名';

  @override
  String get shareCopyCode => '复制代码';

  @override
  String get shareCopyLink => '复制链接';

  @override
  String get shareCopyInvite => '复制邀请';

  @override
  String get shareCodeCopied => '已复制代码';

  @override
  String get shareInviteCopied => '已复制邀请';

  @override
  String get shareWebOnOpen => '任何拥有链接的人都可以在浏览器中阅读，但不能修改。';

  @override
  String get partBox => '方框';

  @override
  String get partRounded => '圆角方框';

  @override
  String get partCircle => '圆';

  @override
  String get partDiamond => '菱形';

  @override
  String get partCell => '电池';

  @override
  String get partBattery => '电池组';

  @override
  String get partAc => '交流电源';

  @override
  String get partSwitchOpen => '断开的开关';

  @override
  String get partSwitchClosed => '闭合的开关';

  @override
  String get partResistor => '电阻';

  @override
  String get partResistorZigzag => '电阻（折线）';

  @override
  String get partVariableResistor => '可变电阻';

  @override
  String get partThermistor => '热敏电阻';

  @override
  String get partLdr => '光敏电阻';

  @override
  String get partLamp => '灯泡';

  @override
  String get partDiode => '二极管';

  @override
  String get partLed => '发光二极管';

  @override
  String get partCapacitor => '电容';

  @override
  String get partInductor => '电感';

  @override
  String get partFuse => '保险丝';

  @override
  String get partMotor => '电动机';

  @override
  String get partAmmeter => '电流表';

  @override
  String get partVoltmeter => '电压表';

  @override
  String get partGround => '接地';

  @override
  String get partJunction => '连接点';

  @override
  String get partAnd => '与门';

  @override
  String get partOr => '或门';

  @override
  String get partNot => '非门';

  @override
  String get partNand => '与非门';

  @override
  String get partNor => '或非门';

  @override
  String get partXor => '异或门';

  @override
  String get partXnor => '同或门';

  @override
  String get partConvexLens => '凸透镜';

  @override
  String get partConcaveLens => '凹透镜';

  @override
  String get partConcaveMirror => '凹面镜';

  @override
  String get partConvexMirror => '凸面镜';

  @override
  String get partPlaneMirror => '平面镜';

  @override
  String get partMale => '男性';

  @override
  String get partMaleCarrier => '男性，携带者';

  @override
  String get partMaleHas => '男性，患者';

  @override
  String get partFemale => '女性';

  @override
  String get partFemaleCarrier => '女性，携带者';

  @override
  String get partFemaleHas => '女性，患者';

  @override
  String get partPointIn => '包含';

  @override
  String get partPointOut => '不包含';

  @override
  String get partCommit => '提交';

  @override
  String get partMerge => '合并';

  @override
  String get partStateStart => '开始';

  @override
  String get partStateEnd => '结束';

  @override
  String get partPerson => '人';

  @override
  String get partComputer => '台式机';

  @override
  String get partLaptop => '笔记本电脑';

  @override
  String get partPhone => '手机';

  @override
  String get partPrinter => '打印机';

  @override
  String get partServer => '服务器';

  @override
  String get partRouter => '路由器';

  @override
  String get partSwitch => '交换机';

  @override
  String get partFirewall => '防火墙';

  @override
  String get partCloud => '云';

  @override
  String get flowTurn => '旋转';

  @override
  String get flowMoveAll => '移动整个图示';

  @override
  String get logicTable => '真值表';

  @override
  String get chartAxisUp => '纵轴';

  @override
  String get chartAxisAcross => '横轴';

  @override
  String get serverRecoverUse => '使用恢复码';

  @override
  String get serverRecoverBody =>
      '当你的所有设备都无法进入服务器时，用它重新进入。Openote 会让这台设备登录，服务器会给你一个新的恢复码，旧的随即失效。';

  @override
  String get serverRecoverGo => '重新进入';

  @override
  String get serverRecoveryNewBody =>
      '这个新的恢复码取代了旧的。旧的已不能使用。请把它放在安全的地方，不要放在这台设备上。';

  @override
  String get serverErrRecoveryCode => '这个恢复码不对。请检查每个字符。';

  @override
  String get serverNotFinished => '未完成';

  @override
  String get serverContinue => '继续';

  @override
  String get serverNotFinishedRemove => '移除';

  @override
  String get serverNotFinishedRemoveTitle => '从列表中移除这个服务器？';

  @override
  String get serverNotFinishedRemoveBody =>
      '托管账户里已经创建的内容会保留。Openote 只是不再记得它开始过这个服务器。';

  @override
  String get serverNotFinishedLost =>
      '这个设置无法在这台设备上继续。它的代码没有被保存。请使用你保存的文件中的恢复码。如果设置从未进行到那一步，服务器就是空的。你的托管账户里已创建的内容会保留在那里。';

  @override
  String get markingTitle => '评分';

  @override
  String get markingFull => '满分';

  @override
  String get markingHalf => '一半';

  @override
  String get markingNone => '零分';

  @override
  String get markingTotal => '总分';

  @override
  String get markingSend => '发送';

  @override
  String get markingSent => '已发送';

  @override
  String get markingDraft => '草稿';

  @override
  String get markingQuestion => '题目';

  @override
  String get markingOutOf => '满分';

  @override
  String get markingMarks => '分数';

  @override
  String get markingWorth => '分值';

  @override
  String get markingWorthRemove => '移除分值';

  @override
  String get markingSendAll => '全部发送';

  @override
  String get markingBack => '你的分数和反馈已送达';

  @override
  String get markingNotSent => '尚未发送';

  @override
  String get markingShow => '查看';

  @override
  String get feedbackTitle => '反馈';

  @override
  String get feedbackEmpty => '这一页还没有反馈。';

  @override
  String get feedbackNote => '备注';

  @override
  String get feedbackAdd => '添加';

  @override
  String get feedbackWords => '文字';

  @override
  String get feedbackInstead => '改为';

  @override
  String get feedbackUse => '采用';

  @override
  String get feedbackUsed => '已采用';

  @override
  String get feedbackOpen => '待处理';

  @override
  String get feedbackResubmit => '重新提交';

  @override
  String get decisionPending => '待审';

  @override
  String get decisionApproved => '已批准';

  @override
  String get decisionChanges => '需要修改';

  @override
  String get decisionRejected => '已拒绝';

  @override
  String get handoutShownAsHandedIn => '按提交时的样子显示，不能在这里修改。';

  @override
  String get markingNext => '下一个';

  @override
  String get markingOf => '/';

  @override
  String get feedbackDone => '完成';

  @override
  String get markingWaiting => '等待发送';

  @override
  String get viewerMissingTitle => '无法获取网页查看器';

  @override
  String get viewerMissingBody => '没有它，分享链接无法在浏览器中打开。你可以稍后在“服务器”中添加。要不带它继续吗？';

  @override
  String get viewerMissingGoOn => '不带它继续';

  @override
  String get cfSignOut => '退出登录';

  @override
  String get cfErrNoBrowser => 'Openote 无法在此设备上打开浏览器。请在电脑上设置和更新服务器。';

  @override
  String get serverErrBroken => '服务器出了问题，没有正常回应。请稍后再试。';

  @override
  String serverErrDetails(String said) {
    return '详情：$said';
  }

  @override
  String get serverUpdatesCheckFailed => '服务器无法检查是否有更新版本。请稍后再试。';

  @override
  String get shareWebNoViewer => '此服务器还没有网页查看器，所以这些链接只能在 Openote 中打开。';

  @override
  String viewerOpenTitle(String what) {
    return '打开“$what”';
  }

  @override
  String get viewerOpen => '打开';

  @override
  String shareWatching(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 人在浏览器中打开过',
    );
    return '$_temp0';
  }

  @override
  String get shareNoLink => '还没有链接';

  @override
  String get shareMakeLink => '创建链接';

  @override
  String get shareAnyoneWithLink => '拿到链接的人可以';

  @override
  String get shareMoreOptions => '更多选项';

  @override
  String get shareFewerOptions => '更少选项';

  @override
  String get shareReadOut => '可朗读的代码';

  @override
  String get shareAddPeople => '按姓名或邮箱添加人员';

  @override
  String get shareFindNone => '此服务器上没有匹配的人。他们可以通过链接加入。';

  @override
  String get shareAdd => '添加';

  @override
  String shareAddedToast(String name) {
    return '已添加$name';
  }

  @override
  String get serverNewShared => '新';

  @override
  String serverSharedBy(String name) {
    return '由$name分享';
  }

  @override
  String get shareFindOld => '此服务器需要先更新才能查找人员。请在“服务器”中更新。';

  @override
  String get shareAddAs => '添加为';

  @override
  String get arrowManyToMany => '多对多';

  @override
  String get arrowExactlyOne => '恰好一个';

  @override
  String get arrowZeroOrOne => '零或一个';

  @override
  String get arrowOneOrMany => '一个或多个';

  @override
  String get arrowZeroOrMany => '零个或多个';

  @override
  String get arrowStart => '起点';

  @override
  String get arrowEnd => '终点';

  @override
  String get arrowSwap => '交换两端';

  @override
  String get arrowInheritance => '继承';

  @override
  String get arrowRealisation => '实现';

  @override
  String get arrowAssociation => '关联';

  @override
  String get arrowDirected => '单向关联';

  @override
  String get arrowDependency => '依赖';

  @override
  String get arrowAggregation => '聚合';

  @override
  String get arrowComposition => '组合';

  @override
  String get arrowCall => '调用';

  @override
  String get arrowSignal => '信号';

  @override
  String get arrowReply => '返回';

  @override
  String get arrowLost => '丢失的消息';

  @override
  String get arrowMessage => '消息';

  @override
  String get arrowDot => '圆点';

  @override
  String get partPointOn => '无限延伸';

  @override
  String get numberLineStep => '间隔';

  @override
  String get layoutStartWith => '从这里开始';

  @override
  String get layoutBlank => '空白';

  @override
  String get layoutBlankLine => '一个空白分区';

  @override
  String get layoutClass => '班级';

  @override
  String get layoutProject => '项目';

  @override
  String get layoutSecLessons => '课程';

  @override
  String get layoutSecHomework => '作业';

  @override
  String get layoutSecRevision => '复习';

  @override
  String get layoutSecNotes => '笔记';

  @override
  String get layoutSecTasks => '任务';

  @override
  String get layoutSecDecisions => '决定';

  @override
  String get layoutClassTeamLine => '每位成员都有自己的“我的作业”';

  @override
  String get layoutProjectTeamLine => '大家一起协作';

  @override
  String get layoutBlankTeamLine => '按此服务器的默认方式';

  @override
  String get classFoundTitle => '班级笔记本';

  @override
  String get classFoundParts => '已找到：内容库 · 协作空间 · 仅教师';

  @override
  String classFoundStudents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个学生文件夹',
      one: '1 个学生文件夹',
      zero: '没有学生文件夹',
    );
    return '$_temp0';
  }

  @override
  String get classFoundNote => '它会作为一个笔记本导入。学生文件夹保留为分组。';

  @override
  String get teamLeadsOnly => '仅负责人';

  @override
  String get sendClassTitle => '发送到团队';

  @override
  String get sendClassTeam => '团队';

  @override
  String get sendClassNotJoined => '尚未加入';

  @override
  String get sendClassSend => '发送';

  @override
  String get sendClassWorking => '正在发送';

  @override
  String get sendClassDone => '已发送';

  @override
  String get sendClassStopped => '已停止。再次发送即可继续。';

  @override
  String get sendClassNote => '只有该学生和负责人能看到其作业。';

  @override
  String get layoutSaveTitle => '保存为模板';

  @override
  String get layoutForEveryone => '对所有人';

  @override
  String get layoutNameHint => '模板名称';

  @override
  String get layoutSaveButton => '保存';

  @override
  String get rayMeasures => '测量';

  @override
  String get rayReal => '实像';

  @override
  String get rayVirtual => '虚像';

  @override
  String get panelMove => '移动';

  @override
  String get panelEdgeLeft => '左侧';

  @override
  String get panelEdgeRight => '右侧';

  @override
  String get panelEdgeBottom => '底部';

  @override
  String get viewerZoomIn => '放大';

  @override
  String get viewerZoomOut => '缩小';

  @override
  String get viewerPrevious => '上一个';

  @override
  String get partGateIn => '输入';

  @override
  String get partGateOut => '输出';

  @override
  String get nbNameLabel => '名称';

  @override
  String get importNotebookTitle => '导入笔记本';

  @override
  String get importWhere => '它现在在哪里？';

  @override
  String get importFromApp => '来自其他应用';

  @override
  String get importFromOpenote => '来自 Openote';

  @override
  String get importOneNoteLine => '粘贴链接、使用导出的文件或登录。';

  @override
  String get importMarkdownLine => '以 .md 文件保存的笔记。';

  @override
  String get importFolderLine => '此设备或云端中的笔记本文件夹。';

  @override
  String get importCopyLine => '别人发给你的 Openote 文件。';

  @override
  String get importBackupLine => '从备份中找回笔记本。';

  @override
  String get importGitLine => '下载保存在 git 中的笔记本。';

  @override
  String get oneNoteLinkIntro => '粘贴 OneNote 笔记本的链接。任何人都无需登录。';

  @override
  String get oneNoteLinkLabel => 'OneNote 链接';

  @override
  String get oneNoteStepsTitle => '在 OneNote 中获取链接';

  @override
  String get oneNoteStepShare => '打开笔记本并选择“共享”。';

  @override
  String get oneNoteStepAnyone => '选择“知道链接的任何人都可以查看”。';

  @override
  String get oneNoteStepCopy => '复制链接并粘贴到这里。';

  @override
  String get oneNoteImportThis => '导入此笔记本';

  @override
  String get oneNoteOtherWays => '其他方式';

  @override
  String get oneNoteImportingTitle => '正在从 OneNote 导入';

  @override
  String get linkNothingAdded => '你的笔记本中没有添加任何内容。';

  @override
  String linkPercent(int percent) {
    return '$percent%';
  }

  @override
  String get shareEndsNever => '永不结束';

  @override
  String shareEndsMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 分钟后结束',
    );
    return '$_temp0';
  }

  @override
  String shareEndsHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 小时后结束',
    );
    return '$_temp0';
  }

  @override
  String shareEndsOn(String when) {
    return '$when 结束';
  }

  @override
  String get shareEnded => '已结束';

  @override
  String get shareEndsNeverItem => '永不';

  @override
  String get shareEnds30m => '30 分钟';

  @override
  String get shareEnds6h => '6 小时';

  @override
  String get shareEnds1d => '1 天';

  @override
  String get shareEnds1w => '1 周';

  @override
  String get shareEnds1mo => '1 个月';

  @override
  String get shareEndsPick => '选择日期';

  @override
  String get shareNoPasscode => '无通行码';

  @override
  String get sharePasscodeOn => '通行码已开启';

  @override
  String get sharePasscodeTitle => '通行码';

  @override
  String get sharePasscodeHint => '有链接和通行码的人无需申请即可进入。';

  @override
  String get sharePasscodeNew => '新通行码';

  @override
  String get sharePasscodeNewTip => '旧通行码将失效，使用过它的浏览器也会停止。';

  @override
  String get sharePasscodeCopied => '已复制通行码';

  @override
  String sharePasscodeLine(String code) {
    return '通行码：$code';
  }

  @override
  String get passcodeLabel => '通行码';

  @override
  String get passcodeWrong => '通行码不对。';

  @override
  String get passcodeLocked => '尝试次数过多。请一小时后再试。';

  @override
  String get viewerEnded => '此链接已结束。请向所有者索取新链接。';

  @override
  String get nbdPartPictures => '图片和文件';

  @override
  String get nbdPartPicturesTip => '你添加的图片、PDF 和其他文件';

  @override
  String get nbdPartDrawings => '绘图';

  @override
  String get nbdPartDrawingsTip => '笔绘图的每一次保存';

  @override
  String get nbdPartGit => 'Git 历史';

  @override
  String get nbdPartGitTip => '笔记本文件夹内的 Git 文件夹';

  @override
  String get nbdLargestFiles => '最大的文件';

  @override
  String get lfTitle => '最大的文件';

  @override
  String get lfAll => '全部';

  @override
  String get lfDrawings => '绘图';

  @override
  String get lfPictures => '图片';

  @override
  String get lfFiles => '文件';

  @override
  String lfTotal(String size) {
    return '文件共 $size';
  }

  @override
  String get lfEmpty => '这里没有内容。';

  @override
  String get lfBin => '在回收站中';

  @override
  String lfBinPages(int count) {
    return '$count 页';
  }

  @override
  String get lfEarlier => '绘图的早期保存';

  @override
  String get lfEarlierNote => '现在没有页面显示这些内容。保留它们用于早期版本和同步。';

  @override
  String get lfUnused => '不在任何页面上';

  @override
  String get lfUnusedNote => '没有页面显示这些内容。不足 14 天的文件会保留，以防页面还在同步中。';

  @override
  String lfSaves(int count) {
    return '$count 次保存';
  }

  @override
  String lfDrawingSaves(int count) {
    return '$count 次绘图保存';
  }

  @override
  String lfPictureCount(int count) {
    return '$count 张图片';
  }

  @override
  String lfPdfCount(int count) {
    return '$count 个 PDF';
  }

  @override
  String lfFileCount(int count) {
    return '$count 个文件';
  }

  @override
  String get lfDelete => '删除';

  @override
  String get lfShowFiles => '显示文件';

  @override
  String get lfHideFiles => '隐藏文件';

  @override
  String get lfOnePdf => 'PDF';

  @override
  String get lfOnePicture => '图片';

  @override
  String get lfOneFile => '文件';

  @override
  String get lfDeleteTitle => '删除此文件？';

  @override
  String lfDeleteWhat(String size) {
    return '这将永久删除 $size。';
  }

  @override
  String lfDeleteFromPages(int count, String names) {
    return '它会从显示它的 $count 个页面中移除（$names）。';
  }

  @override
  String get lfDeleteHistory => '这些页面的早期版本将无法再显示它。';

  @override
  String get lfDeleteShared => '此笔记本是共享的，所以会为所有共享者删除。';

  @override
  String get lfDeleteServer => '服务器会立即不再计入，并在 30 天内清除它的副本。';

  @override
  String get lfDeleteNoUndo => '此操作无法撤销。';

  @override
  String get lfDeleteRefused => '未删除。某个页面的文字引用了此文件，所以保留。';

  @override
  String get lfEarlierTitle => '删除早期保存？';

  @override
  String lfEarlierBody(String size) {
    return '这将删除 $size 没有页面显示的绘图早期保存。你的绘图保持不变。最近 14 天的保存会保留。页面的早期版本将无法再显示其较早的绘图。';
  }

  @override
  String get lfEarlierNone => '还没有足够旧的早期保存可以删除。';

  @override
  String get lfDeleteNothing => '没有删除任何内容。';

  @override
  String lfDeleted(String size) {
    return '已删除。此设备释放了 $size。';
  }

  @override
  String lfDeletedStuck(String size) {
    return '已删除。释放了 $size，但另一个程序正在使用部分文件，所以暂时保留。';
  }

  @override
  String get lfGoTo => '前往';

  @override
  String get lfOneDrawing => '绘图';

  @override
  String get lfEarlierThis => '此页面的早期保存';

  @override
  String get lfOpenBin => '打开回收站';

  @override
  String lfEarlierPageBody(String size) {
    return '这将永久删除此页面 $size 的早期保存。页面上的绘图保持不变。';
  }

  @override
  String nbdFreeUpGain(String size) {
    return '预计可释放约 $size。';
  }

  @override
  String get serversAddButton => '添加服务器';

  @override
  String get serversMakeOwn => '创建我自己的';

  @override
  String get serversMakeOwnHint => '设置一台新服务器';

  @override
  String get serversJoinHint => '有人发给了你';

  @override
  String get serversRecover => '恢复服务器';

  @override
  String get serversRecoverHint => '重新进入，或完成一次设置';

  @override
  String get serversRecoverCodeTitle => '恢复码';

  @override
  String get serversRecoverCodeHint => '当你所有设备都无法进入时使用';

  @override
  String get serversRecoverWaitingTitle => '等待设置的服务器';

  @override
  String get serversRecoverWaitingHint => '你有它的地址和设置码。用它们完成设置，或恢复存档。';

  @override
  String get serverSignInHeading => '人们如何登录';

  @override
  String get serverSafetyHeading => '安全';

  @override
  String get serversMore => '更多';

  @override
  String get serverPageOverview => '概览';

  @override
  String get serverOverviewUpdateReady => '更新已就绪';

  @override
  String serverOverviewNeeds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 件事需要你处理',
      one: '有 1 件事需要你处理',
    );
    return '$_temp0';
  }

  @override
  String get serverOverviewAllWell => '一切正常';

  @override
  String get serverOverviewWell => '正常';

  @override
  String get serverPeopleSearchHint => '按姓名或邮箱搜索';

  @override
  String get serverPeopleNone => '没有匹配的人。';

  @override
  String get serverPeopleAllRoles => '所有人';

  @override
  String get serverErrNotAllowed => '此账户无法在这台服务器上执行该操作。';

  @override
  String get serverErrLimit => '你已达到此服务器对每个人的上限。请联系管理员。';

  @override
  String get serverErrSignedOut => 'Openote 无法登录服务器。请关闭此窗口再重新打开。';

  @override
  String get serverErrPaused => '你对此服务器的访问已暂停。请询问管理员。';

  @override
  String get serverErrDeviceOut => '此设备已从服务器退出登录。请重新加入后再使用。';

  @override
  String get serverErrUpdating => '服务器正在更新。请一分钟后再试。';

  @override
  String get serverErrTooBig => '这超出了此服务器允许的范围。';

  @override
  String get serverRunsOn => '运行于';

  @override
  String get serverWebTitle => '在浏览器中管理';

  @override
  String serverWebHint(String address) {
    return '在 $address 登录';
  }

  @override
  String get serverWebOpenTip => '打开浏览器并自动登录';

  @override
  String get serverWebSignedIn => '已登录的浏览器';

  @override
  String get serverWebThis => '此浏览器';

  @override
  String get panelTitle => '管理此服务器';

  @override
  String get panelCode => '“添加设备”中的代码';

  @override
  String get panelCodeWrong => '此代码无效。请在 Openote 中生成新的代码。';

  @override
  String get panelLinkUsed => '此链接已使用或已过期。请在 Openote 中再次按“打开”。';

  @override
  String get panelOff => '浏览器管理已关闭。管理员可在 Openote 中开启。';

  @override
  String get panelNotAdmin => '你不能管理此服务器。';

  @override
  String get panelEnded => '你已退出登录。';

  @override
  String get serverErrAppOnly => '请在 Openote 应用中执行此操作。';

  @override
  String get serverActInBrowser => '通过浏览器';

  @override
  String serverActWebIn(String who) {
    return '$who 已登录以管理服务器';
  }

  @override
  String serverActWebOut(String who) {
    return '$who 已退出登录';
  }

  @override
  String get serverRoles => '角色';

  @override
  String get roleNew => '新建角色';

  @override
  String get roleManager => '经理';

  @override
  String get roleGuest => '访客';

  @override
  String get roleCan => '可以';

  @override
  String get roleOpens => '可打开';

  @override
  String get roleAddCollection => '添加合集';

  @override
  String get roleNoCollections => '合集在“笔记本”中创建。';

  @override
  String get roleOwnNote => '个人自己的笔记本需本人同意后才会打开。';

  @override
  String get roleEverything => '可以执行所有操作';

  @override
  String get roleNewGet => '新成员的角色';

  @override
  String get roleAnyoneElse => '其他人';

  @override
  String get roleAddAddress => '添加邮箱后缀';

  @override
  String get roleAfterAt => '@ 后面的部分';

  @override
  String get roleAddressNote => '首次通过登录加入时，邮箱地址才会生效。';

  @override
  String get roleCopy => '复制角色';

  @override
  String get roleDelete => '删除角色';

  @override
  String get roleNameHint => '角色名称';

  @override
  String get roleMakeNotebooks => '创建笔记本';

  @override
  String get roleShareNotebooks => '共享笔记本';

  @override
  String get roleMakeTeams => '创建团队';

  @override
  String get roleRunTeams => '管理所有团队';

  @override
  String get roleRunTeamsTip => '重命名团队并选择成员。其笔记本仍不可打开';

  @override
  String get roleArrange => '整理合集';

  @override
  String get roleLayouts => '为所有人创建模板';

  @override
  String get roleSeePeople => '按姓名查找所有人';

  @override
  String get roleLetIn => '允许他人加入团队';

  @override
  String get roleManagePeople => '管理人员';

  @override
  String get roleManagePeopleTip => '查看邮箱并暂停人员。生成可以其身份登录的代码，从而打开其笔记本';

  @override
  String get roleActivity => '查看活动';

  @override
  String get roleMemberPages => '在成员页面上书写';

  @override
  String get roleErrTaken => '已有同名角色。';

  @override
  String get roleErrInUse => '新成员会获得此角色。请先为他们选择其他角色。';

  @override
  String get roleErrAddress => '这不是邮箱后缀。请按 school.edu 的格式输入。';

  @override
  String get roleErrOutranked => '对方的权限比你高，需由管理员操作。';

  @override
  String get roleErrOpens => '有角色可打开该合集，只有管理员能向其中放入内容。';

  @override
  String get serverApprovalRoles => '更改角色';

  @override
  String get shareAddPeopleRoles => '添加人员或角色';

  @override
  String get shareRoleTag => '角色';

  @override
  String get shareByCollection => '通过所在合集';

  @override
  String rolePeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 人',
      zero: '无人',
    );
    return '$_temp0';
  }

  @override
  String roleDeleteTitle(String name) {
    return '删除“$name”？';
  }

  @override
  String get roleDeleteBody => '所有人仍留在此服务器上。仅凭此角色可打开的内容将不再对他们开放。';

  @override
  String roleFrom(String role) {
    return '来自$role';
  }

  @override
  String serverActRoles(String who) {
    return '$who 更改了角色';
  }

  @override
  String serverActAgree(String who) {
    return '$who 更改了可打开其笔记本的角色';
  }

  @override
  String get serverNoOneWaiting => '没有人在等待。';

  @override
  String get passkeysTitle => '通行密钥';

  @override
  String get passkeyAdd => '添加通行密钥';

  @override
  String get passkeyAddTip => '用于登录和确认重要更改';

  @override
  String get passkeyUse => '使用通行密钥';

  @override
  String get passkeyNeeded => '请先在“账户”中添加通行密钥。';

  @override
  String get passkeyNeedsCode => '请使用新代码登录后再添加通行密钥。';

  @override
  String get passkeyNotUsed => '没有任何更改。请重试，或在 Openote 应用中操作。';

  @override
  String get passkeySignInNot => '未使用通行密钥。请重试或使用代码。';

  @override
  String get passkeyPress => '用于确认是你本人。';

  @override
  String get passkeyOffer => '重要更改需要通行密钥。它使用你的指纹、面容或 PIN。';

  @override
  String get passkeyKnown => '此设备已有通行密钥。';

  @override
  String get passkeysNotHere => '通行密钥在这里无法使用。请在 Openote 应用中进行重要更改。';

  @override
  String get passkeyUnknown => '此通行密钥在这里无法使用。';

  @override
  String serverActPasskeyAdd(String who) {
    return '$who 添加了通行密钥';
  }

  @override
  String serverActPasskeyRemove(String who) {
    return '$who 移除了通行密钥';
  }

  @override
  String get serverApprovalSigninCustom => '更改你的组织自己的登录';

  @override
  String get serverApprovalSigninCustomOff => '关闭你的组织自己的登录';

  @override
  String get serverApprovalSigninOrgs => '更改哪些组织可以通过登录加入';

  @override
  String get serverActSomeone => '某人';

  @override
  String serverActAbout(String about, String when) {
    return '$about · $when';
  }

  @override
  String serverActShare(String who) {
    return '$who 共享了一个笔记本';
  }

  @override
  String serverActShareChange(String who) {
    return '$who 更改了某人在笔记本中的权限';
  }

  @override
  String serverActShareRemove(String who) {
    return '$who 取消了某人对笔记本的访问';
  }

  @override
  String serverActShareStop(String who) {
    return '$who 停止共享一个笔记本';
  }

  @override
  String serverActAccess(String who) {
    return '$who 更改了谁可以打开笔记本';
  }

  @override
  String serverActDiscover(String who) {
    return '$who 更改了谁可以找到笔记本';
  }

  @override
  String serverActWebOn(String who) {
    return '$who 允许在浏览器中打开一个笔记本';
  }

  @override
  String serverActWebOff(String who) {
    return '$who 不再允许在浏览器中打开一个笔记本';
  }

  @override
  String serverActLinkEnds(String who) {
    return '$who 更改了链接的到期时间';
  }

  @override
  String serverActLinkPasscode(String who) {
    return '$who 更改了链接的通行码';
  }

  @override
  String get serverActLinkBlocked => '通行码错误次数过多，一个链接已被阻止';

  @override
  String get serverActLinkViewed => '一个笔记本的链接首次在浏览器中被打开';

  @override
  String serverActNotebookRename(String who) {
    return '$who 重命名了一个笔记本';
  }

  @override
  String serverActNotebookArchive(String who) {
    return '$who 归档了一个笔记本';
  }

  @override
  String serverActNotebookBack(String who) {
    return '$who 恢复了一个笔记本';
  }

  @override
  String serverActNotebookMove(String who) {
    return '$who 将一个笔记本移到了另一个合集';
  }

  @override
  String serverActTeamMove(String who) {
    return '$who 将一个团队移到了另一个合集';
  }

  @override
  String serverActTeamCreate(String who) {
    return '$who 创建了一个团队';
  }

  @override
  String serverActTeamChange(String who) {
    return '$who 更改了一个团队的信息';
  }

  @override
  String serverActTeamArchive(String who) {
    return '$who 归档了一个团队';
  }

  @override
  String serverActTeamBack(String who) {
    return '$who 恢复了一个团队';
  }

  @override
  String serverActTeamDelete(String who) {
    return '$who 删除了一个团队';
  }

  @override
  String serverActTeamHandover(String who) {
    return '$who 将一个团队交给了其他人';
  }

  @override
  String serverActTeamAdd(String who) {
    return '$who 将某人添加到团队';
  }

  @override
  String serverActTeamRole(String who) {
    return '$who 更改了某人在团队中的角色';
  }

  @override
  String serverActTeamRemove(String who) {
    return '$who 将某人移出了团队';
  }

  @override
  String serverActTeamLeave(String who) {
    return '$who 离开了一个团队';
  }

  @override
  String serverActCollectionCreate(String who) {
    return '$who 创建了一个合集';
  }

  @override
  String serverActCollectionChange(String who) {
    return '$who 更改了一个合集';
  }

  @override
  String serverActCollectionDelete(String who) {
    return '$who 删除了一个合集';
  }

  @override
  String serverActRename(String who) {
    return '$who 更改了自己的名字';
  }

  @override
  String serverActJoinAsk(String who) {
    return '$who 请求加入';
  }

  @override
  String serverActJoinDecline(String who) {
    return '$who 拒绝了某人的加入请求';
  }

  @override
  String serverActCodePause(String who) {
    return '$who 暂停了一个代码';
  }

  @override
  String serverActCodeResume(String who) {
    return '$who 重新启用了一个代码';
  }

  @override
  String serverActCodePerson(String who) {
    return '$who 为某人生成了登录代码';
  }

  @override
  String serverActCodeDevice(String who) {
    return '$who 生成了用于添加设备的代码';
  }

  @override
  String serverActPropose(String who) {
    return '$who 请另一位管理员同意一项更改';
  }

  @override
  String serverActWithdraw(String who) {
    return '$who 撤回了一项请求';
  }

  @override
  String serverActRequestFailed(String who) {
    return '$who 同意了一项请求，但没有成功';
  }

  @override
  String serverActSetup(String who) {
    return '$who 设置了服务器';
  }

  @override
  String get serverActRecovery => '恢复代码已被使用';

  @override
  String get serverActFromArchive => '服务器已从存档恢复';

  @override
  String get serverActLogKept => '服务器恢复到较早时间时保留了此日志';

  @override
  String get serverActLogNotKept => '服务器恢复到较早时间时丢失了部分日志';

  @override
  String serverActUpdateStart(String who) {
    return '$who 开始更新服务器';
  }

  @override
  String serverActUpdateAuto(String who) {
    return '$who 更改了自动更新';
  }

  @override
  String serverActUpdated(String version) {
    return '服务器已更新到 $version';
  }

  @override
  String get serverActUpdateFailed => '一次服务器更新没有成功';

  @override
  String serverActRestoreFailed(String who) {
    return '$who 尝试恢复备份，但没有成功';
  }

  @override
  String serverActSignedIn(String who) {
    return '$who 已登录';
  }

  @override
  String serverActSignedInNew(String who) {
    return '$who 通过登录加入';
  }

  @override
  String serverActSigninLink(String who) {
    return '$who 添加了一种登录方式';
  }

  @override
  String serverActSigninUnlink(String who) {
    return '$who 移除了一种登录方式';
  }

  @override
  String serverActSigninCustom(String who) {
    return '$who 更改了组织自己的登录';
  }

  @override
  String serverActSigninCustomOff(String who) {
    return '$who 关闭了组织自己的登录';
  }

  @override
  String serverActSigninOrgs(String who) {
    return '$who 更改了哪些组织可以通过登录加入';
  }

  @override
  String serverBackupFirst(String time) {
    return '第一次备份将在 $time 进行。';
  }

  @override
  String get serverInviteHeading => '邀请成员';

  @override
  String serverOverviewPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '成员',
    );
    return '$_temp0';
  }

  @override
  String serverErrBusyMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes 分钟',
    );
    return '服务器正在限制请求。请在$_temp0后重试。';
  }

  @override
  String serverErrBusyHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours 小时',
    );
    return '服务器正在限制请求。请在$_temp0后重试。';
  }

  @override
  String get serverSignInOrgsNone => '还没有';

  @override
  String get serverSignInOrgsById => '按 ID 添加';

  @override
  String get serverSignInOrgsIdLabel => '目录 ID';

  @override
  String get serverSignInOrgsNameLabel => '名称（可选）';

  @override
  String get serverSignInOrgsRemove => '移除';

  @override
  String get serverSignInApp => '你自己的 Google 或 Microsoft 应用';

  @override
  String get serverSignInAppOff => '未设置';

  @override
  String get serverSignInOrgsAddId => '添加';

  @override
  String serverTimeIn(String time, String place) {
    return '$place时间 $time';
  }

  @override
  String get dkThrough => '访问方式';

  @override
  String get dkThroughCloudflareHint => '使用您在 Cloudflare 上拥有的网址';

  @override
  String get dkThroughTailscaleHint => '使用 Tailscale 提供的地址。您需要一个 Tailscale 账户。';

  @override
  String get tsTitle => '连接您的 Tailscale 账户';

  @override
  String get tsBody => '在浏览器中登录 Tailscale。请使用您自己的账户，不要使用单位或大学的账户。';

  @override
  String get tsSignIn => '使用 Tailscale 登录';

  @override
  String get tsGetting => '正在下载服务器和 Tailscale';

  @override
  String get tsWaiting => '正在等待浏览器';

  @override
  String tsApproval(String device) {
    return '此 Tailscale 网络需要批准每台新设备。请在那里批准 $device，此页面会自动继续。';
  }

  @override
  String get tsOpen => '打开 Tailscale';

  @override
  String tsSignedIn(String network) {
    return '已登录 $network';
  }

  @override
  String get tsPublicTitle => '哪些内容会公开';

  @override
  String get tsPublicBody =>
      '任何人都可以打开此地址，但只有您邀请的人才能进入。此设备上的其他内容都无法访问。该地址也会出现在公开的安全网站列表中。';

  @override
  String get tsPlan =>
      '此方式使用 Tailscale Funnel。Tailscale 仍将其视为测试版并限制速度。其 Personal 套餐仅限非商业用途。';

  @override
  String get tsMakePublic => '公开';

  @override
  String get tsAllow => '请在浏览器页面中允许 Funnel。只有网络的所有者或管理员可以操作。此页面会自动继续。';

  @override
  String get tsErrNoPage => '此 Tailscale 网络不允许公开地址。请让管理员开启 Funnel，或使用其他账户。';

  @override
  String get tsErrOpen => 'Tailscale 无法公开该地址。没有打开其他任何内容。';

  @override
  String get tsWorkingNote => '新地址最多可能需要 10 分钟才能使用。';

  @override
  String get tsEndsTitle => '保持可访问';

  @override
  String tsEndsBody(String device, String date) {
    return 'Tailscale 将于 $date 让服务器退出登录。请在 $device 旁边的菜单中选择“Disable key expiry”。';
  }
}
