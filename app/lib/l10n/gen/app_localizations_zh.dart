// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class LZh extends L {
  LZh([String locale = 'zh']) : super(locale);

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
  String get barBlankOut => '把选中的内容挖空';

  @override
  String get barBlankOutNeedsSelection => '请先选中要挖空的文字。';

  @override
  String get barBold => '加粗  (Ctrl+B)';

  @override
  String get barBulletList => '项目符号列表';

  @override
  String get barCheckbox => '复选框';

  @override
  String get barClickIntoTextBox => '点进文本框才能设置格式';

  @override
  String get barDefinitionCard => '定义卡';

  @override
  String get barDueDateChange => '修改截止日期…';

  @override
  String get barDueDateClear => '清除截止日期';

  @override
  String get barDueDatePickerConfirm => '设定';

  @override
  String get barDueDatePickerTitle => '截止日期';

  @override
  String get barDueDateSet => '截止日期…';

  @override
  String get barEquationBadge => '公式';

  @override
  String get barEraserSplit => '从擦过的地方把笔画断开';

  @override
  String get barEraserWhole => '碰到哪一笔就整笔擦掉';

  @override
  String get barEscWhenDone => '完成后按 Esc';

  @override
  String get barExport => '导出';

  @override
  String get barExportCanvas => '用于 Obsidian Canvas (.canvas)';

  @override
  String get barExportInk => '只导出手写 (.inkml)';

  @override
  String get barExportMarkdown => 'Markdown (.md)';

  @override
  String get barExportNotebook => '把整个笔记本保存为文件夹和文件…';

  @override
  String get barExportNotebookBusy => '正在保存笔记本…';

  @override
  String barExportPageProgress(int done, int total) {
    return '第 $done 页，共 $total 页…';
  }

  @override
  String get barExportPdf => 'PDF (.pdf)';

  @override
  String get barExportPdfPicture => 'PDF — 页面图像';

  @override
  String get barExportPrint => '打印…';

  @override
  String get barExportTip => '导出页面…';

  @override
  String barExportedTo(String path) {
    return '已导出到 $path';
  }

  @override
  String get barFindOnPage => '在页面中查找';

  @override
  String get barFindOnPageTip => '在页面中查找  (Ctrl+F)';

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
  String get barInkDefaultColour => '默认墨迹 — 跟随页面';

  @override
  String get barInkHighlighterColourTitle => '荧光笔的颜色';

  @override
  String get barInkMoreColours => '更多颜色…';

  @override
  String get barInkPickColour => '从页面上拾取颜色';

  @override
  String get barInkPickingHint => '点击页面上的任意内容以使用它的颜色';

  @override
  String get barInlineCode => '行内代码';

  @override
  String get barItalic => '斜体  (Ctrl+I)';

  @override
  String get barLassoHint => '圈住手写内容即可选中 — 然后拖动或删除';

  @override
  String get barMakeCardFromLine => '把这一行做成记忆卡';

  @override
  String get barNewCard => '新建记忆卡';

  @override
  String get barNumberedList => '编号列表';

  @override
  String get barOpenStudyPanel => '打开复习面板';

  @override
  String get barPageOverview => '页面总览';

  @override
  String get barPenProximity =>
      '触控笔靠近页面时自动切换到手写。\n笔悬停时若改选其他工具，会一直保持，直到笔离开\n再回来。笔的尾端（或绘制时按住的笔杆按键）用来擦除。';

  @override
  String barPenSize(String size) {
    return '笔迹粗细 $size';
  }

  @override
  String get barPenSizeExact => '精确大小…';

  @override
  String get barPlanner => '日程';

  @override
  String get barPlannerEmpty => '日程 — 所有日期集中在一处';

  @override
  String barPlannerOverdue(int count) {
    return '日程 — 今天或已逾期 $count 项';
  }

  @override
  String barPlannerToday(int count) {
    return '日程 — 今天 $count 项';
  }

  @override
  String get barQuestionCard => '问题卡';

  @override
  String get barQuote => '引用';

  @override
  String get barRedo => '重做  (Ctrl+Y)';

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
    return '无法保存：$reason';
  }

  @override
  String get barSettings => '设置';

  @override
  String get barSettingsTip => '设置…';

  @override
  String get barStrikethrough => '删除线';

  @override
  String get barStudy => '复习';

  @override
  String barStudyDue(int due, int total, String countdown) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total 张卡片',
    );
    return '本节共 $_temp0，其中 $due 张待复习$countdown';
  }

  @override
  String get barStudyEmpty => '复习 — 把某一行标记为问题或定义，就能做成卡片';

  @override
  String barStudyExamCountdown(String when) {
    return ' · 考试 $when';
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
  String get barTagLine => '标记这一行（待办、重要、问题…）';

  @override
  String barTagged(String tags) {
    return '已标记：$tags';
  }

  @override
  String get barTextColour => '设置文字颜色';

  @override
  String get barTextFont => '文字字体…';

  @override
  String get barTextSize => '文字大小（磅）';

  @override
  String get barTextSizeDisabled => '点进文本框才能改字号';

  @override
  String get barToolEraser => '橡皮擦  (E)';

  @override
  String get barToolHighlighter => '荧光笔  (H)';

  @override
  String get barToolLasso => '套索选择手写内容';

  @override
  String get barToolPen => '钢笔  (P)';

  @override
  String get barToolSelect => '选择／移动  (V)';

  @override
  String get barToolText => '文字  (T)';

  @override
  String get barUnderline => '下划线  (Ctrl+U)';

  @override
  String get barUndo => '撤销  (Ctrl+Z)';

  @override
  String barUpdateTo(String version) {
    return '更新到 $version…';
  }

  @override
  String get canvasDeleteSelection => '删除  (Del)';

  @override
  String get canvasGroupSelection => '组合  (Ctrl+G)';

  @override
  String get canvasUngroupSelection => '取消组合  (Ctrl+Shift+G)';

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
  String get commonDelete => '删除';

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
  String get commonOpenEllipsis => '打开…';

  @override
  String get commonSkip => '跳过';

  @override
  String importBringingIn(String name, int done, int total) {
    return '正在导入“$name” — $total 页中的第 $done 页…';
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
      other: '已导入 $count 页，但无法导入 $detail。',
    );
    return '$_temp0';
  }

  @override
  String get importEmptyNotebook => '该笔记本中没有页面。';

  @override
  String get importFailedGeneric => '无法导入该笔记本。';

  @override
  String importFoundPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '共 $count 页要导入。开始…',
    );
    return '$_temp0';
  }

  @override
  String importFoundSections(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '找到 $count 个分区 — 正在查看内容…',
    );
    return '$_temp0';
  }

  @override
  String get importLookingAround => '正在查看您的笔记本…';

  @override
  String importPartialBroke(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '中途出了点问题，但已导入的 $count 页在这里。Openote 稍后会自行完成其余部分。',
    );
    return '$_temp0';
  }

  @override
  String importPartialThrottled(String detail, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$detail 已导入的 $count 页在这里。Openote 稍后会自行完成其余部分，您也可以随时重新开始。',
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
      other: '已停止 — 保留了已导入的 $count 页。您可以随时完成。',
    );
    return '$_temp0';
  }

  @override
  String get importStopping => '正在停止…';

  @override
  String importThrottled(int seconds) {
    return 'Microsoft 要求 Openote 放慢速度 — $seconds 秒后继续。已导入的内容不会丢失。';
  }

  @override
  String get importThrottledSoon =>
      'Microsoft 要求 Openote 放慢速度 — 稍后继续。已导入的内容不会丢失。';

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
  String get insertEquationTip => 'Alt+=';

  @override
  String get insertFile => '文件';

  @override
  String get insertFlashcardItem => '记忆卡';

  @override
  String get insertGroupBringIn => '引入';

  @override
  String get insertGroupLinkUp => '关联';

  @override
  String get insertGroupWrite => '书写';

  @override
  String get insertLinkToPage => '链接到页面';

  @override
  String get insertPageLink => '页面链接';

  @override
  String get insertPageWindow => '页面窗口';

  @override
  String get insertPdfAsCard => '作为卡片 — 在弹窗中打开';

  @override
  String insertPdfFailed(String reason) {
    return 'PDF 导入失败：$reason';
  }

  @override
  String insertPdfImported(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已导入 $count 张幻灯片',
    );
    return '$_temp0$where — 拿起笔就能在上面写。幻灯片里的文字可以搜索。';
  }

  @override
  String get insertPdfOntoThisPage => '到本页';

  @override
  String get insertPdfPerSlide => '每张幻灯片一页';

  @override
  String get insertPdfPrintout => '作为讲义放在本页';

  @override
  String get insertPdfSlides => 'PDF 幻灯片';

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
  String get insertTextBox => '文本框';

  @override
  String get insertVideo => '视频';

  @override
  String get insertVideoTip => '课堂录像，或任意网页链接';

  @override
  String get linkEdit => '编辑链接…';

  @override
  String mathSemanticLabel(String latex) {
    return '公式：$latex';
  }

  @override
  String navAllCount(int total) {
    return '全部 $total 项';
  }

  @override
  String get navBinEmpty => '没有已删除的内容。';

  @override
  String get navBinItems => '项目';

  @override
  String get navBinNotebooks => '笔记本';

  @override
  String navBinRetention(int days) {
    return '这里的内容会在 $days 天后被彻底删除。';
  }

  @override
  String get navClose => '关闭';

  @override
  String get navCollapse => '收起导航栏  (Ctrl+\\)';

  @override
  String get navColour => '颜色';

  @override
  String get navColourDefault => '默认';

  @override
  String get navComingUp => '即将到来';

  @override
  String get navDeleteForever => '永久删除';

  @override
  String navDeleteForeverBody(String title, String caveat) {
    return '“$title”及其所有页面都将被永久删除，无法撤销。$caveat';
  }

  @override
  String get navDeleteForeverTitle => '彻底删除？';

  @override
  String get navDeletePermanently => '彻底删除';

  @override
  String navDeletedGroup(String title) {
    return '已将分区组“$title”移至回收站';
  }

  @override
  String navDeletedPage(String title) {
    return '已将页面“$title”移至回收站';
  }

  @override
  String navDeletedSection(String title) {
    return '已将分区“$title”移至回收站';
  }

  @override
  String navDeletesInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days 天后删除',
    );
    return '$_temp0';
  }

  @override
  String get navDeletesSoon => '即将删除';

  @override
  String navExamCountdown(String when, String countdown) {
    return '考试 $when · $countdown…';
  }

  @override
  String get navExpand => '展开导航栏  (Ctrl+\\)';

  @override
  String get navSectionsHeader => '分区';

  @override
  String get navNewSectionOrGroup => '新建分区或分区组';

  @override
  String get dropMoveAbove => '移到上方';

  @override
  String get dropMoveBelow => '移到下方';

  @override
  String get dropMakeSubpage => '设为子页面';

  @override
  String get dropGroupTogether => '归为一组';

  @override
  String get dropMoveIntoGroup => '移入该组';

  @override
  String get dropMoveToSection => '移到此分区';

  @override
  String get navBinEmptyAction => '清空';

  @override
  String get navBinEmptyTitle => '清空回收站？';

  @override
  String get navBinEmptyBody => '里面的所有内容都将被永久删除，且无法撤销。';

  @override
  String get navBinEmptySharedNote => '共享文件夹中的笔记本只会从这台设备上移除。';

  @override
  String navBinDeleteOneBody(String title) {
    return '“$title”将被永久删除，且无法撤销。';
  }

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
  String get navBinWhenToday => '今天';

  @override
  String get navBinWhenYesterday => '昨天';

  @override
  String navBinWhenDaysAgo(int days) {
    return '$days 天前';
  }

  @override
  String get reviewTitle => '检查文字';

  @override
  String reviewChip(int count) {
    return '$count 项待检查';
  }

  @override
  String get reviewChipClear => '没有写作问题';

  @override
  String get reviewTooltip => '检查文字（F7）';

  @override
  String get reviewChecking => '正在检查文字…';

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
  String get reviewRemove => '删除';

  @override
  String get reviewAllClear => '本页没有需要检查的内容。';

  @override
  String reviewFixedSpelling(int count) {
    return '已修正 $count 处拼写错误';
  }

  @override
  String reviewFixedGrammar(int count) {
    return '已修正 $count 处语法错误';
  }

  @override
  String reviewFixedPunctuation(int count) {
    return '已修正 $count 处标点错误';
  }

  @override
  String get navHideSections => '隐藏分区列表';

  @override
  String get navRecent => '最近';

  @override
  String get navHomeEmpty => '这里还什么都没有。\n\n右键点击页面并选择「收藏」即可固定；你打开过的页面会出现在「最近」里。';

  @override
  String get navRecentTip => '最近的页面和收藏';

  @override
  String get navInPageContent => '在页面内容中';

  @override
  String get navLinkCopied => '链接已复制 — 可以粘贴到任何页面';

  @override
  String navLockedCannotDelete(String title) {
    return '“$title”已锁定。请先移除密码再删除。';
  }

  @override
  String navLockedNotEncrypted(String title) {
    return '“$title”已锁定。它只是在 Openote 里被隐藏，文件本身并未加密。';
  }

  @override
  String get navMenuAddFavourite => '加入收藏';

  @override
  String get navMenuCopyLink => '复制页面链接';

  @override
  String get navMenuDelete => '删除';

  @override
  String get navMenuDuplicate => '复制';

  @override
  String get navMenuExportSectionPdf => '把分区导出为 PDF…';

  @override
  String get navMenuLock => '用密码锁定…';

  @override
  String get navMenuMakeSubpage => '设为子页面';

  @override
  String get navMenuMoveBackOut => '取消子页面';

  @override
  String get navMenuMoveDown => '下移';

  @override
  String get navMenuMoveToGroup => '移动到分区组…';

  @override
  String get navMenuMoveUp => '上移';

  @override
  String get navMenuNewPage => '新建页面';

  @override
  String get navMenuPrint => '打印…';

  @override
  String get navMenuPrintSection => '打印分区…';

  @override
  String get navMenuRecentChanges => '最近的修改…';

  @override
  String get navMenuRemoveExam => '移除考试日期';

  @override
  String get navMenuRemoveFavourite => '取消收藏';

  @override
  String get navMenuRemovePasscode => '移除密码…';

  @override
  String get navMenuRename => '重命名';

  @override
  String get navMenuSetExam => '设置考试日期…';

  @override
  String get navMenuSharePdf => '以 PDF 分享…';

  @override
  String get navMenuSortAZ => '按标题排序';

  @override
  String get navMenuSortEdited => '按最后修改时间排序';

  @override
  String get navMoveSectionTo => '把分区移动到…';

  @override
  String navNewPageIn(String section) {
    return '在 $section 中新建页面';
  }

  @override
  String get navNewSection => '新建分区';

  @override
  String get navNewSectionGroup => '新建分组';

  @override
  String get navNoGroupTopLevel => '（不属于任何组 — 顶层）';

  @override
  String navNoMatches(String query) {
    return '没有找到“$query”';
  }

  @override
  String get navNoPages => '还没有页面';

  @override
  String get navNoSections => '还没有分区。\n新建一个即可开始。';

  @override
  String get navNotebooksTip => '笔记本 — 切换、重命名、复制、导入';

  @override
  String get navOpen => '打开';

  @override
  String navPasscodeRemoved(String title) {
    return '已移除“$title”的密码。';
  }

  @override
  String get navRecycleBin => '回收站';

  @override
  String get navRestore => '还原';

  @override
  String get navSave => '保存';

  @override
  String navSavedTo(String path) {
    return '已保存到 $path';
  }

  @override
  String get navSearchHint => '搜索或跳转到…';

  @override
  String get navSection => '分区';

  @override
  String get navShowSections => '显示分区列表';

  @override
  String get navUndo => '撤销';

  @override
  String get navUntitled => '无标题';

  @override
  String nbCheckingPageProgress(int done, int total) {
    return '正在检查第 $done 页，共 $total 页…';
  }

  @override
  String get nbCheckingPages => '正在检查页面…';

  @override
  String get nbConfirmBin => '移到回收站？之后可以从这里还原。';

  @override
  String get nbConfirmBinShared =>
      '这个笔记本在共享文件夹里。从这台设备上移除它，它仍会留在文件夹和你的其他设备上——随时可以用“打开”再添加回来。';

  @override
  String get nbRemoveFromComputer => '从这台设备移除';

  @override
  String get nbDeleteEverywhere => '到处删除…';

  @override
  String nbDeleteEverywhereTitle(String title) {
    return '到处删除“$title”？';
  }

  @override
  String get nbDeleteEverywhereBody => '这会把它从共享文件夹里删掉，所有使用该文件夹的设备都会失去它。无法撤销。';

  @override
  String get nbDeleteEverywhereConfirm => '到处删除';

  @override
  String nbRemoveSharedTitle(String title) {
    return '从这台设备移除“$title”？';
  }

  @override
  String get nbRemoveSharedBody => '它仍留在共享文件夹和你的其他设备上。随时可以用“打开”再添加回来。';

  @override
  String get nbCoreMissing =>
      'OneNote 导入需要 Rust 内核 — 请编译 onote_core.dll（见 rust/onote_core/INTEGRATION.md）。';

  @override
  String get nbCreate => '创建';

  @override
  String get nbDuplicate => '复制';

  @override
  String nbDuplicateGroup(int copies, String title, int pages, String size) {
    return '“$title”有 $copies 份副本 · 每份 $pages 页 · 可释放 $size';
  }

  @override
  String get nbDuplicates => '可能重复 · 标题相同且页数相同';

  @override
  String get nbDuplicatesHint => '保留最大的那个 — 较小的通常是中途中断的导入。删除的副本会进入回收站。';

  @override
  String get nbGetStarted => '开始使用';

  @override
  String get nbImport => '导入';

  @override
  String get nbImportBusy => '已经有一个导入在进行 — 一次只能导入一个。';

  @override
  String get nbImportGit => '从 git 地址导入';

  @override
  String get nbImportDriveFolder => '从 Drive 文件夹打开';

  @override
  String get nbImportInto => '导入到新的笔记本';

  @override
  String get nbImportMarkdown => 'Markdown 文件夹';

  @override
  String get nbImportOne => 'OneNote 分区 (.one)';

  @override
  String get nbImportOnepkg => 'OneNote 笔记本 (.onepkg)';

  @override
  String get nbImportStarted => '正在后台导入 — 你可以继续做别的，完成后角落的卡片会提示。';

  @override
  String nbImportedFromOneNote(String what, String strokeNote) {
    return '已从 OneNote 导入 $what。$strokeNote';
  }

  @override
  String nbImportedNamed(String name) {
    return '已导入 $name';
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
  String nbImportedProgress(String done) {
    return '已导入 $done';
  }

  @override
  String nbInBin(int days) {
    return '在回收站中 · $days 天后删除';
  }

  @override
  String get nbMoveToBin => '移到回收站';

  @override
  String get nbNameHint => '笔记本名称';

  @override
  String get nbNeedsNativeCore =>
      'OneNote 导入需要 Rust 内核 — 请编译 onote_core.dll 并放在程序旁边。';

  @override
  String get nbNew => '新建';

  @override
  String get nbNewTitle => '新建笔记本';

  @override
  String get nbNoMarkdown => '那个文件夹里没有找到 Markdown 文件。';

  @override
  String get nbNothingToRepair => '没有需要修复的内容 — 所有页面都是最新的。';

  @override
  String get nbOneFileEmpty => '没能从那个 .one 文件里读出任何内容。';

  @override
  String get nbOnePkgFileType => 'OneNote 笔记本包';

  @override
  String nbOpenCount(int count) {
    return '已打开 $count 个';
  }

  @override
  String get nbOpenThis => '打开这个笔记本';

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
  String get nbRepair => '修复';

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
  String objectRowBackground(String kind) {
    return '背景：$kind';
  }

  @override
  String get objectRowBackgroundBlank => '空白';

  @override
  String get objectRowBackgroundDotted => '点阵';

  @override
  String get objectRowBackgroundGrid => '方格';

  @override
  String get objectRowBackgroundRuled => '横线';

  @override
  String get objectRowCanvasMode => '画布模式：无边界 — 点击切换到分页';

  @override
  String get objectRowCharacters => '字符';

  @override
  String get objectRowCharactersNoSpaces => '不含空格';

  @override
  String get objectRowLandscape => '横向';

  @override
  String get objectRowLandscapeSuffix => ' 横向';

  @override
  String objectRowMinutes(int n) {
    return '$n 分钟';
  }

  @override
  String objectRowPageMode(String paper, String landscape) {
    return '分页模式：$paper$landscape — 点击切换到画布';
  }

  @override
  String get objectRowPaperSize => '纸张大小';

  @override
  String get objectRowReadingTime => '阅读时间';

  @override
  String get objectRowSnapOff => '对齐网格：关 — 自由摆放';

  @override
  String get objectRowSnapOn => '对齐网格：开（拖动时显示网格）';

  @override
  String get objectRowWordCount => '本页字数 — 点击查看字符数和阅读时间';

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
  String get objectRowZoomFit => '缩放以显示全部内容';

  @override
  String get objectRowZoomIn => '放大  (Ctrl+=)';

  @override
  String get objectRowZoomOut => '缩小  (Ctrl+-)';

  @override
  String objectRowZoomPercent(int percent) {
    return '$percent%';
  }

  @override
  String get objectRowZoomReset => '回到 100% 并回到页首  (Ctrl+0)';

  @override
  String get onboardingCloudAction => '登录';

  @override
  String get onboardingCloudBody => '登录 Microsoft 并选择一个笔记本。无需先导出，任何设备都能用。';

  @override
  String get onboardingCloudTitle => '从 OneNote 导入笔记';

  @override
  String get onboardingExportMacNote =>
      '如果用的是 Mac，或者只有商店版：可以一个分区一个分区地导出为 .one，或者找一台 Windows 电脑生成 .onepkg。Openote 从不登录你的 Microsoft 账号 — 它只读取你交给它的文件。';

  @override
  String get onboardingExportSteps =>
      '1. 打开 Windows 版 OneNote（桌面版 — 商店版和网页版无法导出）。\n2. 等笔记本同步完成，确保内容都在这台设备上。\n3. 文件 ▸ 导出 ▸ 笔记本 ▸ OneNote 程序包 (*.onepkg)，然后点导出。\n4. 回到这里选择那个文件。';

  @override
  String get onboardingExportTitle => '从 OneNote 导出';

  @override
  String get onboardingFreshAction => '从空白开始';

  @override
  String get onboardingFreshBody => '一个空白笔记本，可以直接开始写。之后随时可以导入笔记。';

  @override
  String get onboardingFreshTitle => '新建笔记本';

  @override
  String get onboardingImportDone => '你的笔记本准备好了';

  @override
  String get onboardingImportRunning => '继续做你的事 — 这在后台进行，完成后角落的卡片会提示。';

  @override
  String onboardingImportingFile(String fileName) {
    return '正在导入 $fileName';
  }

  @override
  String get onboardingNoNativeCore => 'OneNote 导入需要原生内核，而这个版本没有包含它。';

  @override
  String get onboardingOneNoteAction => '选择文件…';

  @override
  String get onboardingOneNoteBody =>
      '从 .onepkg 导入页面、格式、图片、手写和标记。在后台进行 — 你可以继续做别的。';

  @override
  String get onboardingOneNoteHideSteps => '隐藏步骤';

  @override
  String get onboardingOneNoteHowTo => '怎么导出？';

  @override
  String get onboardingOneNoteTitle => '把笔记从 OneNote 搬过来';

  @override
  String get onboardingOnePkgFileType => 'OneNote 笔记本包';

  @override
  String get onboardingOpenFailed => 'Openote 无法打开那个笔记本。';

  @override
  String onboardingReadFailed(String reason) {
    return '无法读取该文件：$reason';
  }

  @override
  String get onboardingStartWriting => '开始书写';

  @override
  String get onboardingStep1Body =>
      '在任意位置点击就能开始写 — 文本框出现在你点击的地方，而且只有你开始输入时才出现。用顶部的横条移动它，图片可以从任何地方拖进来。';

  @override
  String get onboardingStep1Title => '页面就是一块画布';

  @override
  String get onboardingStep2Body =>
      '输入 1/2 或按 Alt+=，边写边生成真正的数学排版，既可以单独成框，也可以写在句子中间。「绘图」标签支持触控笔、手指和鼠标。';

  @override
  String get onboardingStep2Title => '公式和手写，就在文字中间';

  @override
  String get onboardingStep3Body =>
      '每个笔记本就是一个开放、可读的文件 — 不用账号，也不会被绑定。把它放进云盘已经在同步的文件夹里，所有设备就能保持一致。';

  @override
  String get onboardingStep3Title => '笔记是属于你自己的文件';

  @override
  String get onboardingSyncAction => '去设置…';

  @override
  String get onboardingSyncBodyAlso => '都不是？那就自己选一个文件夹。';

  @override
  String get onboardingSyncBodyFirst =>
      'Drive、OneDrive、iCloud、Dropbox、Syncthing、NAS — 或者一个 GitHub 仓库。';

  @override
  String get onboardingSyncTitle => '与另一台设备同步';

  @override
  String get oneNoteCloudContinue => '继续使用 Microsoft';

  @override
  String get oneNoteCloudEmpty => '此账户下未找到任何笔记本。';

  @override
  String get oneNoteCloudIntro => 'Openote 将读取你在 OneNote 中的笔记本，不会修改它们。';

  @override
  String get oneNoteCloudLoading => '正在查找你的笔记本…';

  @override
  String get oneNoteCloudNoInk => '表格会适应页面宽度，而不是保留原有宽度；文字颜色和字体也不会导入。';

  @override
  String get oneNoteCloudOther => '使用其他账户';

  @override
  String get oneNoteCloudSignIn => '登录 Microsoft';

  @override
  String get oneNoteCloudSigningIn => '正在等待浏览器…';

  @override
  String get oneNoteCloudTitle => '从 OneNote 导入笔记本';

  @override
  String get oneNoteFileBody =>
      '无需登录，且最为完整：表格会保留原有宽度。需要先在 Windows 版 OneNote 中导出笔记本。';

  @override
  String get oneNoteFileTitle => '使用导出的文件';

  @override
  String get oneNotePickTitle => '选择哪个笔记本？';

  @override
  String get oneNoteSignInBody => '选择一个笔记本即可直接导入，无需事先导出。任何设备都能用。';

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
  String get settingsAiOff => '关 — 可连接 Claude 或其他 AI 助手。';

  @override
  String get settingsAiOn => '已开启 — 本机上的 AI 可以读取你的笔记。';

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
  String get settingsPenButtonHint => '按住即可临时使用该工具。';

  @override
  String get settingsPenTest => '触控笔与触摸测试';

  @override
  String get settingsPenTestHint => '你的触控笔及其按键汇报的内容。';

  @override
  String get settingsShortcuts => '键盘快捷键';

  @override
  String get settingsShortcutsHint => 'Ctrl+/';

  @override
  String get settingsReportProblem => '报告问题或提出想法';

  @override
  String get settingsReportProblemHint => '打开 GitHub，需要一个免费的 GitHub 账号。';

  @override
  String get settingsSpellCheck => '拼写检查';

  @override
  String get settingsTheme => '主题';

  @override
  String get appearanceNightInk => '夜墨';

  @override
  String get appearanceMidnight => '午夜';

  @override
  String get appearanceHighContrast => '高对比度';

  @override
  String get settingsMatchComputer => '跟随我的设备';

  @override
  String get settingsMatchComputerHint => '设备切换浅色或深色时，自动切换外观。';

  @override
  String get settingsWhenLight => '设备为浅色时';

  @override
  String get settingsWhenDark => '设备为深色时';

  @override
  String get settingsThemeGallery => '外观';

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
  String get settingsThemeSystem => '跟随系统';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsTouchDrawing => '用手指绘图';

  @override
  String get settingsTouchDrawingHint => '双指始终用于平移和缩放。';

  @override
  String settingsUpToDate(String version) {
    return '已是最新版本（$version 就是最新版）。';
  }

  @override
  String settingsVersion(String version) {
    return 'Openote $version';
  }

  @override
  String get settingsWelcomeTour => '新手导览';

  @override
  String get settingsWelcomeTourHint => '三分钟了解画布的用法。';

  @override
  String get settingsWhatsNew => '更新内容';

  @override
  String get settingsWriting => '书写与绘图';

  @override
  String get shellAlreadyUpToDate => '已经是最新的了。';

  @override
  String get shellCheatSheet =>
      'V 选择 · T 文字 · P 钢笔 · H 荧光笔 · E 擦除 · Ctrl+Z 撤销 · Ctrl+滚轮 缩放';

  @override
  String get shellCloseEsc => '关闭 (Esc)';

  @override
  String get shellCreateFirstPage => '创建第一页';

  @override
  String get shellDemoNothingSaved => '演示版 — 内容不会保存';

  @override
  String get shellEmptyBody => '你在这里做的一切都留在自己的设备上，\n用的是属于你自己的开放格式。';

  @override
  String get shellEmptyTitle => '一页空白，等你来写';

  @override
  String get shellFindOnThisPage => '在本页中查找…';

  @override
  String get shellHeadingsHint => '在行首输入 # 就能变成标题 — 大纲会在你书写时自动生成。';

  @override
  String get shellLinkedFrom => '被链接自';

  @override
  String get shellLinksTo => '链接到';

  @override
  String get shellNextMatch => '下一个匹配 (Enter)';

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
  String get shellNothingReplaced => '没有替换任何内容';

  @override
  String shellPageLocked(String title) {
    return '“$title”已锁定';
  }

  @override
  String get shellPreviousMatch => '上一个匹配 (Shift+Enter)';

  @override
  String shellPulled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已获取 $count 处改动',
    );
    return '$_temp0';
  }

  @override
  String get shellReplace => '替换';

  @override
  String get shellReplaceAll => '全部';

  @override
  String get shellReplaceWith => '替换为…';

  @override
  String shellReplaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已替换 $count 处',
    );
    return '$_temp0';
  }

  @override
  String shellRustLinked(String build) {
    return 'Rust 内核（onote-core）已链接，保存时会计算本页内容的哈希值。\n$build';
  }

  @override
  String get shellRustMissing => '正在使用纯 Dart 引擎。编译 onote-core 库即可链接 Rust 内核。';

  @override
  String get shellSavedLocally => '这一页已保存到你本地的 .onote 文件中。';

  @override
  String get shellSavedOnDevice => '已保存在本机';

  @override
  String get shellSaving => '正在保存…';

  @override
  String shellTagGroup(String tag, int count) {
    return '$tag（$count）';
  }

  @override
  String get shellTagTheLine => '标记当前所在的行';

  @override
  String get shellTagsHint =>
      '标记用来标注某一行 — 待办、重要、问题、定义 — 方便你以后找回、复习，或者给它加个截止日期。';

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
  String get touchDrawAuto => '自动（以笔为准）';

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
  String get updateSavedClosing => '你的笔记已保存。Openote 会关闭、完成更新，然后自动重新打开。';

  @override
  String get updateWillRestart => '系统会先保存你的笔记。安装更新时 Openote 会关闭，完成后自动重新打开。';

  @override
  String get updateInstallYourself => '你需要自己下载并安装。';

  @override
  String get updateNotNow => '暂不更新';

  @override
  String get updateNow => '立即更新';

  @override
  String get updateDownload => '前往下载';

  @override
  String get settingsGrammarCheck => '检查语法';

  @override
  String get settingsAutoCorrect => '输入时自动更正小的拼写错误';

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
  String get settingsWritingEnglishOnly =>
      '语法、拼写自动更正和大小写目前只适用于英语。其他语言下这些功能保持关闭。';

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
  String get navOpening => '正在打开此笔记本…';

  @override
  String get openFolderTitle => '从文件夹打开笔记本';

  @override
  String get openFolderBody =>
      '请选择存放笔记本的文件夹，例如 Google Drive、OneDrive 或 Dropbox 中的文件夹。Openote 会在其中查找笔记本。';

  @override
  String get openFolderChoose => '选择文件夹…';

  @override
  String get openFolderNone =>
      '那里没有找到笔记本。请选择存放笔记本的文件夹，或笔记本自己的文件夹（名称以 .onotebook 结尾）。';

  @override
  String get openFolderLooking => '正在查找笔记本…';

  @override
  String get openFolderAndroidHint =>
      '请选择存放笔记本的文件夹。在 Google Drive 中通常是名为“Openote”的那个。然后点按“使用此文件夹”。';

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
  String get protectBetaHeadline => '测试版：这只会在 Openote 里隐藏该页面，还不会加密它。';

  @override
  String get protectBetaBody =>
      '目前，任何拿到你笔记本文件的人仍然可以读取该页面，而且忘记的密码无法找回。真正的加密功能正在计划中。';

  @override
  String get protectPasscode => '密码';

  @override
  String get protectPasscodeAgain => '再次输入密码';

  @override
  String get protectAskAgain => '再次询问…';

  @override
  String get protectLock => '锁定';

  @override
  String get protectEnterPasscode => '请输入密码。';

  @override
  String get protectMismatch => '两次输入不一致。';

  @override
  String get protectWrong => '密码不正确。';

  @override
  String get protectPolicyAlways => '每次打开时';

  @override
  String get protectPolicyTenMinutes => '10 分钟内';

  @override
  String get protectPolicyOneHour => '1 小时内';

  @override
  String get protectPolicySession => '直到关闭 Openote';

  @override
  String get linkTitleNew => '链接';

  @override
  String get linkTitleEdit => '编辑链接';

  @override
  String get linkTextToShow => '显示的文字';

  @override
  String get linkNothingSelected => '没有选中任何可以变成链接的内容';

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
  String get linkBadAddress =>
      '这看起来不是 Openote 能打开的地址。可以试试 https://example.com 这样的地址';

  @override
  String get linkNoCaret => '请先把光标放到链接要放的位置。';

  @override
  String get linkOneLine => '链接必须在同一行内。请选中同一行里的文字。';

  @override
  String get linkOnObject => '图片、表格或卡片不能加链接。请把链接加在文字上。';

  @override
  String get linkOnMaths => '公式不能加链接——方括号属于公式本身。';

  @override
  String get linkBrackets => '链接文字不能包含方括号。请选择不含方括号的内容。';

  @override
  String get linkNested => '这段文字已经有格式或链接。请选择普通文字，或点进链接里编辑它。';

  @override
  String get alertsTitle => '上课前提醒';

  @override
  String get alertsIntro =>
      'Openote 可以在课表中的事项开始前弹出提醒。它会根据名称判断每个日程的类型，所以请只选你真正想被打断的类型。';

  @override
  String get alertsPreset => '上课前 10 分钟提醒我';

  @override
  String get alertsAllOff => '全部关闭';

  @override
  String get alertsWhileRunning =>
      '提醒只在 Openote 里显示，所以只有在它运行时才会提醒你。错过的提醒会在你下次打开时留在这个面板里。';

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
  String get eventKindOther => '其他所有';

  @override
  String get commonOk => '确定';

  @override
  String get saveProblemNotAddedShort => '没有添加成功';

  @override
  String get saveProblemNotAdded =>
      'Openote 无法保存你刚添加的图片或文件，所以它不在你的笔记本里。\n\n请检查磁盘是否已满、笔记本所在文件夹是否设为只读，然后重新粘贴或拖入。';

  @override
  String get saveProblemNotOnDriveShort => '尚未发送到 Drive';

  @override
  String get saveProblemNotOnDrive =>
      '你的更改已保存在这部手机上。暂时无法发送到 Drive 文件夹（没有网络，或无法访问该文件夹），等能访问时会自动发送。';

  @override
  String get saveProblemNotRecordedShort => '已保存，但未记录';

  @override
  String get saveProblemNotRecorded =>
      'Openote 已把你的笔记保存在这台设备上，但无法把这次更改写入此笔记本的历史记录。\n\n你的其他设备、备份和共享文件夹都从历史记录读取，因此在恢复正常之前它们可能会落后。你写的内容没有丢失。\n\n请检查磁盘是否已满、笔记本所在文件夹是否设为只读，以及 OneDrive 或 Google Drive 等云应用是否已处理完它。每次保存时 Openote 都会重试。';

  @override
  String get saveProblemPageShort => '未能保存 — 更改仍在内存中';

  @override
  String get saveProblemPage =>
      'Openote 无法把此页面保存到你的设备上。\n\n你的更改仍在屏幕上，下次你输入或关闭窗口时 Openote 会再试一次。第一次关闭窗口时，窗口会保持打开，方便你解决问题；如果再次关闭，Openote 将不保存这些更改直接退出。\n\n请检查磁盘是否已满，以及笔记本是否在其他程序中打开。';

  @override
  String get saveProblemPicturesShort => '部分图片可能丢失';

  @override
  String saveProblemPictures(int count) {
    return 'Openote 会在此笔记本自己的文件夹里为每张图片和绘图保留第二份副本，好让你的其他设备和备份也能显示它们。\n\n其中有 $count 个，Openote 在这台设备上的任何地方都找不到完好的数据——第二份副本里没有，笔记本自己的工作文件里也没有。在它们重新出现之前（来自其他设备、备份，或重新添加图片），凡是用到它们的地方都会显示为空白，这台设备和其他设备都一样。\n\n请检查磁盘是否已满、文件夹是否设为只读，然后关闭笔记本再重新打开。每次打开时 Openote 都会重试。';
  }

  @override
  String get saveProblemListLockedShort => '你的笔记本列表已锁定';

  @override
  String get saveProblemNewerShort => '只读 — 由更新版 Openote 创建';

  @override
  String get saveProblemNewer =>
      '此笔记本包含由更新版本的 Openote 做出的更改，当前版本无法读取。\n\n因此 Openote 会在不改动它的情况下显示此笔记本。其中的内容都很安全，你在这里的任何操作都不会损坏它——但你现在输入的内容不会被保留。\n\n把 Openote 更新到最新版本后即可再次编辑。';

  @override
  String get saveProblemListShort => '无法保存笔记本列表';

  @override
  String get saveProblemList =>
      'Openote 无法保存你的笔记本列表和设置。第一次关闭窗口时，窗口会保持打开。请检查磁盘后重试，或再次关闭窗口直接退出。';

  @override
  String get mcpTitle => 'AI 访问';

  @override
  String get mcpIntro =>
      '让 AI 助手（例如 Claude）阅读和搜索你的笔记、向你提问，并根据笔记制作抽认卡。它只在 Openote 打开时、只在这台设备上工作，它添加的任何内容都是普通编辑：按 Ctrl+Z 即可撤销。';

  @override
  String get mcpPasscodeNote =>
      '设了密码的内容保持私密：即使你已解锁，AI 助手也看不到、改不了。密码锁住的是 Openote，而不是文件本身，所以能打开你设备上文件的 AI 工具仍可能读取它。';

  @override
  String mcpCouldNotStart(String error) {
    return '无法启动：$error';
  }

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
  String get mcpRestartHint => 'AI 助手会在启动时寻找 Openote。如果你的助手之前已经打开，请重启它。';

  @override
  String mcpClientIsSetUp(String name) {
    return '$name — 已设置';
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
      'ChatGPT 网站无法连接：它的连接器运行在 OpenAI 的服务器上，看不到你的设备。上面的按钮是给桌面应用用的，它从这台设备读取设置。Gemini 应用和网站一样——它的 CLI 有按钮。';

  @override
  String get mcpCopyAddress => '复制地址';

  @override
  String get mcpCopyConfiguration => '复制配置';

  @override
  String get mcpOtherTools => '其他 AI 工具（高级）';

  @override
  String get mcpOtherToolsBody =>
      'Openote 支持 MCP，这是 AI 工具连接应用的标准。任何支持 MCP 的工具都能使用——其中的密钥相当于密码，只粘贴到你信任的工具里。';

  @override
  String mcpListening(String port) {
    return '正在监听端口 $port，仅限这台设备。';
  }

  @override
  String get mcpNotListening => '未在监听。';

  @override
  String get mcpCopyConfig => '复制配置';

  @override
  String get mcpCliIntro => '或者，对于命令行工具，运行一次：';

  @override
  String get mcpCopyCommand => '复制命令';

  @override
  String get mcpCopied => '已复制。其中的密钥相当于密码——只粘贴到你自己的工具里。';

  @override
  String get mcpChatGptUnreadable =>
      '无法读取 ChatGPT 的设置文件，所以 Openote 没有动它。“高级”中的连接信息仍然可用。';

  @override
  String get mcpChatGptUnparsable =>
      'ChatGPT 的设置文件里有 Openote 看不懂的内容，所以没有动它。请复制“高级”中的配置，手动添加。';

  @override
  String mcpSaveFailed(String error) {
    return '无法保存连接：$error';
  }

  @override
  String get mcpChatGptSetUp =>
      '已设置。重启 ChatGPT 桌面应用后，Openote 会出现在它的 MCP 服务器中。网站无法使用——只有这台设备上的应用才能看到 Openote。';

  @override
  String get mcpChatGptSavedOnly =>
      '已保存。在这台设备上安装 ChatGPT 桌面应用或 Codex CLI 后，Openote 就会出现。';

  @override
  String mcpClientUnreadable(String name) {
    return '无法读取 $name 的设置文件，所以 Openote 没有动它。“高级”中的连接信息在任何支持 MCP 的工具里仍然可用。';
  }

  @override
  String mcpClientSetUp(String name) {
    return '已设置。如果 $name 已经打开，请重启它——它会在启动时寻找 Openote。然后问问它关于你笔记的问题，比如“就我这周写的内容考考我”。';
  }

  @override
  String mcpClientNotInstalled(String name) {
    return 'Openote 已就绪，但 $name 似乎还没有安装在这台设备上。安装后连接就会自动生效。';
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
      other: '已导出 $count 张卡片——在 Anki 中用“文件 ▸ 导入”导入',
    );
    return '$_temp0';
  }

  @override
  String get studyForgetTitle => '忘记这个卡组的复习计划？';

  @override
  String studyForgetBody(String scope) {
    String _temp0 = intl.Intl.selectLogic(
      scope,
      {
        'page': '本页的所有卡片都会重新变成新卡片。你的笔记不会被改动。',
        'section': '本分区的所有卡片都会重新变成新卡片。你的笔记不会被改动。',
        'other': '整个笔记本的所有卡片都会重新变成新卡片。你的笔记不会被改动。',
      },
    );
    return '$_temp0';
  }

  @override
  String get studyForget => '忘记';

  @override
  String studyResetCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已重置 $count 张卡片',
    );
    return '$_temp0';
  }

  @override
  String get studyEnd => '结束';

  @override
  String get studyDeckActions => '卡组操作';

  @override
  String get studyExportAnki => '导出到 Anki…';

  @override
  String get studySetExam => '设置考试日期…';

  @override
  String get studyChangeExam => '更改考试日期…';

  @override
  String get studyRemoveExam => '移除考试日期';

  @override
  String get studyForgetSchedule => '忘记复习计划…';

  @override
  String get studyDue => '张待复习';

  @override
  String studyCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 张卡片',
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
  String studyReview(String count) {
    return '复习 $count 张';
  }

  @override
  String get studyAllCaughtUp => '全部完成。';

  @override
  String studyAllCaughtUpNext(String delay) {
    return '全部完成——下一张卡片 $delay后到期。';
  }

  @override
  String studyPracticeAll(String count) {
    return '练习全部 $count 张';
  }

  @override
  String get studyPracticeNote => '练习不会改变你的复习计划。';

  @override
  String get studyThisSection => '学习这个分区';

  @override
  String studyExamWhen(String when) {
    return '考试 $when';
  }

  @override
  String get studyKeepSchedule => '这些卡片会保留复习计划。';

  @override
  String get studyExamGoodLuck => '每张卡片都看过了。祝你好运！';

  @override
  String studyExamUnseenToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '还有 $count 张没看过。',
    );
    return '$_temp0';
  }

  @override
  String studyAllSeen(String count) {
    return '全部 $count 张都看过了——继续保持复习。';
  }

  @override
  String studyToLearn(String count, String perDay) {
    return '还要学 $count 张 · 每天 $perDay 张就能按时学完';
  }

  @override
  String get studyExamToday => '今天考试';

  @override
  String get studySeen => '已看过';

  @override
  String studyNOfM(String n, String total) {
    return '$n / $total';
  }

  @override
  String get studyAddExam => '添加考试日期';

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
    return '连续 $days 天——今天继续保持';
  }

  @override
  String studyStreak(String days, String today) {
    return '连续 $days 天 · 今天 $today 张';
  }

  @override
  String studyActivityTip(String days) {
    return '最近 $days 天的复习';
  }

  @override
  String get studyDeck => '卡组';

  @override
  String get studyNoCards => '这里还没有卡片。';

  @override
  String get studyRecipeQuestion => '给问题加上标记。下面缩进的一行就是答案。';

  @override
  String get studyRecipeDefinition => '给按“术语 — 含义”写的定义加上标记。';

  @override
  String get studyRecipeCloze => '高亮已标记行的一部分，就会改为把这部分挖空。';

  @override
  String get studyCardsAreNotes => '卡片就是你笔记的一种视图，所以编辑笔记就是编辑卡片——不需要另外维护。';

  @override
  String studyReviewedCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '复习了 $count 张卡片',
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
    return '下一张卡片 $delay后到期。';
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
  String get studyExamTodayDot => '今天考试。';

  @override
  String studyUntilExam(String countdown) {
    return '距离考试：$countdown。';
  }

  @override
  String studyUntilExamUnseen(String countdown, String count) {
    return '距离考试：$countdown · 还有 $count 张没看过。';
  }

  @override
  String studyReviewAgain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '再复习这 $count 张',
    );
    return '$_temp0';
  }

  @override
  String studyKeepGoing(String count) {
    return '继续——$count 张待复习';
  }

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
  String studyExamMenu(String when, String countdown) {
    return '考试 $when · $countdown…';
  }

  @override
  String get examDateTitle => '考试日期';

  @override
  String examTitleFor(String section) {
    return '考试 — $section';
  }

  @override
  String examRemoved(String date) {
    return '已移除考试日期（$date）。你的卡片没有变化。';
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
  String get examNoTime => '不指定时间';

  @override
  String get examTimeOptional => '倒计时和复习计划都以整天计算，所以时间是可选的。';

  @override
  String get examShownOnDay => '会在当天显示。倒计时仍以整天计算。';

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
  String get planShowMonth => '显示月历';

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
  String get planDoneAll => '全部完成';

  @override
  String planTimetableError(String error) {
    return '课表：$error。显示的是上一份副本。';
  }

  @override
  String planCalendarNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '关于此日历的 $count 条说明',
    );
    return '$_temp0';
  }

  @override
  String get planShowAll => '显示全部';

  @override
  String get planNothingOnDay => '这一天没有安排。';

  @override
  String get planDoneReminder => '完成此提醒';

  @override
  String get planEmptyHeadline => '还没有带日期的内容。';

  @override
  String get planEmptyBody => '所有带日期的内容都会显示在这里——考试日期、有截止日期的待办、提醒，以及你订阅的课表。';

  @override
  String get planSetExam => '设置考试日期';

  @override
  String get planAddReminder => '添加提醒';

  @override
  String get planSubscribe => '订阅课表';

  @override
  String get planAddDate => '添加日期';

  @override
  String get planAddDateMenu => '添加日期…';

  @override
  String get planMenuReminder => '提醒…';

  @override
  String get planMenuExam => '考试日期…';

  @override
  String get planMenuTask => '本页的截止日期…';

  @override
  String get planMenuSubscribe => '订阅课表…';

  @override
  String get planSettings => '计划设置';

  @override
  String get planChangeTimetable => '更换课表…';

  @override
  String get planAlerts => '上课前提醒…';

  @override
  String get planRemoveTimetable => '移除课表';

  @override
  String get planCalendarNotesMenu => '关于此日历的说明…';

  @override
  String get planTimetable => '课表';

  @override
  String planRefreshError(String name, String error) {
    return '$name — $error。刷新';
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
  String get planGoToNote => '转到笔记';

  @override
  String get planMoveToday => '移到今天';

  @override
  String get planMoveTomorrow => '移到明天';

  @override
  String get planMoveWeek => '推迟一周';

  @override
  String get planPickDateMenu => '选择日期…';

  @override
  String get planDeleteReminder => '删除提醒';

  @override
  String get planClearDate => '清除日期';

  @override
  String get planReadOnly => '来自你的日历——只读';

  @override
  String get planWhichSection => '哪个分区？';

  @override
  String get planTagFirst => '请先在本页标记一行——之后它才能有截止日期。';

  @override
  String get planWhichLine => '哪一行设置截止日期？';

  @override
  String get planEmptyLine => '（空行）';

  @override
  String get planDueDate => '截止日期';

  @override
  String planReminderSet(String time, String when) {
    return '已设置 $when $time 的提醒。Openote 打开时会提醒你——没打开的话也会告诉你。';
  }

  @override
  String get planTimetableAdded => '已添加课表。每次打开 Openote 时都会刷新。';

  @override
  String planCouldNotLoad(String error) {
    return '无法加载该日历：$error';
  }

  @override
  String get planAboutCalendar => '关于此日历';

  @override
  String get planAboutCalendarBody =>
      'Openote 会读取日历文件的常见部分。无法读取或无法准确读取的内容会列在这里，而不是悄悄丢掉。时间按你设备的时区显示。';

  @override
  String get planPickDate => '选择日期';

  @override
  String get planSnooze => '稍后提醒';

  @override
  String get planSnooze10 => '10 分钟';

  @override
  String get planSnoozeHour => '一小时';

  @override
  String get planSnoozeEvening => '今晚（3 小时）';

  @override
  String get planSnoozeTomorrow => '明天';

  @override
  String get planRemindMe => '提醒我';

  @override
  String get planReminderHint => '回头看 2.7 的证明';

  @override
  String get planIn30 => '30 分钟后';

  @override
  String get planInHour => '一小时后';

  @override
  String get planThisEvening => '今晚';

  @override
  String get planTomorrowMorning => '明天早上';

  @override
  String get planNudgeNote => 'Openote 打开时会提醒你。如果到时它是关着的，提醒会在你下次打开时等着你。';

  @override
  String get planSubscribeTitle => '订阅日历';

  @override
  String get planSubscribeBody =>
      '粘贴你的大学课表、Google 日历、Outlook 或 Apple 日历中的日历地址。它通常以 .ics 结尾，也是 Openote 唯一能看到的东西——无需登录，也不会访问你的账户。';

  @override
  String get planReadOnlyNote => '只读、单向：Openote 在你的笔记旁显示课表，从不向它写入任何内容。';

  @override
  String get planSubscribeButton => '订阅';

  @override
  String get planNow => '现在';

  @override
  String get planNext => '接下来';

  @override
  String get planThen => '然后';

  @override
  String get planUntitledEvent => '（无标题日程）';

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
  String get runWarningBody => '代码会在你的设备上运行，并没有被完全隔离。只运行你看得懂并且信任的代码。';

  @override
  String get runWarningRun => '运行';

  @override
  String get runWarningDontRun => '不运行';

  @override
  String get runWarningDontShow => '不再显示';

  @override
  String get studyGettingReady => '正在准备你的卡片……';

  @override
  String get studyGettingReadyNote => '每个笔记本只需要这样做一次，只需片刻。';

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
    return '笔记本已移到 $path。在你的另一台设备上打开 Openote，从同一个文件夹添加它。';
  }

  @override
  String get syncMovedTitle => '已移动——还剩一件事';

  @override
  String syncMovedBody(String folder) {
    return '你的笔记本现在在 $folder 中，其他设备可以从同一个文件夹获取它。';
  }

  @override
  String syncMovedCaveatNote(String folder) {
    return 'Openote 无法替你更改这个设置——它属于 $folder，不属于 Openote。没有它，离线时你的笔记可能打不开。';
  }

  @override
  String get syncOpenFolder => '打开文件夹';

  @override
  String get syncGotIt => '知道了';

  @override
  String syncCouldNotOpen(String path) {
    return '无法打开 $path';
  }

  @override
  String get syncPickerConfirm => '在这里同步';

  @override
  String get syncPhonePickerFailed => '无法在这部手机上打开文件夹选择器。';

  @override
  String get syncStarting => '正在开始…';

  @override
  String get syncDriveDone => '完成。这个笔记本已在你的 Google 云端硬盘中，并会自动保持最新。';

  @override
  String get syncDriveKeepTitle => '把这个笔记本放在 Google 云端硬盘中';

  @override
  String get syncDriveKeepBody =>
      '在你的 Google 云端硬盘中选择一个文件夹，然后点按“使用此文件夹”。Openote 会在其中为这个笔记本建一个文件夹并保持最新，这样你就能在你的其他设备上打开它。无需登录。';

  @override
  String get syncWorking => '正在处理…';

  @override
  String get syncChooseDriveFolder => '选择云端硬盘文件夹';

  @override
  String get syncNotOnDriveYet => '尚未在云端硬盘中';

  @override
  String get syncInGoogleDrive => '在 Google 云端硬盘中';

  @override
  String get syncDriveFailedBody => '你的更改已安全保存在这部手机上。一旦能连接到云端硬盘就会发送。';

  @override
  String get syncCheckingDrive => '正在检查云端硬盘…';

  @override
  String syncDriveAllIn(String when) {
    return '这部手机上的所有内容都在云端硬盘中。$when检查过。';
  }

  @override
  String syncDevicesEdited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '过去一个月内有 $count 台设备编辑过这个笔记本。',
    );
    return '$_temp0';
  }

  @override
  String get syncDriveOpenOnComputer =>
      '要在另一台设备上打开它：在那台设备上打开笔记本列表并选择“打开”。Openote 会在你的 Google 云端硬盘文件夹中找到它。';

  @override
  String get syncCheckDriveNow => '立即检查云端硬盘';

  @override
  String get syncBackUpHere => '备份到这里';

  @override
  String get syncMirrorHere => '镜像到这里';

  @override
  String get syncTitleSyncing => '正在同步';

  @override
  String get syncTitleSetUp => '同步这个笔记本';

  @override
  String get syncIntro =>
      'Openote 通过你的云盘本来就会同步的文件夹进行同步——无需账户，无需登录，也不会访问你云盘的其他内容。每台设备只写入自己的文件，所以你的设备永远不会产生冲突副本。';

  @override
  String get syncMoveElsewhereHeading => '移到别处';

  @override
  String get syncNoCloudFolders =>
      '未检测到云盘文件夹。如果你使用 Drive、OneDrive、iCloud、Dropbox、Nextcloud 或 Syncthing，请先安装它的设备客户端——或者在下方选择任意文件夹（网络共享或 U 盘也可以）。';

  @override
  String get syncChooseFolder => '选择文件夹…';

  @override
  String get syncGitTitle => '用 git 同步';

  @override
  String get syncGitLocalOnly => '开启——仅限这台设备';

  @override
  String get syncCopiesTitle => '额外副本';

  @override
  String get syncCopiesNone => '无';

  @override
  String syncCopiesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已设置 $count 个',
    );
    return '$_temp0';
  }

  @override
  String get syncFilesTitle => '文件在哪里';

  @override
  String get syncFilesSubtitle => '大小、路径和残留文件';

  @override
  String get syncAutoPull => '自动获取更改';

  @override
  String get syncAutoPullHint => '留意其他设备的更改并把它们合并进来。';

  @override
  String get syncWatching => '正在关注这个笔记本。';

  @override
  String get syncNothingArrived => '还没有收到任何内容。';

  @override
  String syncLastChangeSeen(String when) {
    return '$when看到最后一次更改。';
  }

  @override
  String syncLastPull(String when, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$when最后一次获取（$count 处更改）。',
    );
    return '$_temp0';
  }

  @override
  String syncNotWatching(String reason) {
    return '未在关注：$reason。';
  }

  @override
  String get syncWhyNotLogOff => '此版本关闭了更改记录';

  @override
  String get syncWhyNotSwitchedOff => '下方的“自动获取更改”已关闭';

  @override
  String get syncWhyNotNoNotebook => '没有打开笔记本';

  @override
  String get syncWhyNotNoLog => '这个笔记本还没有更改记录';

  @override
  String get syncWhyNotNoOps => '这个笔记本还没有更改文件夹；第一次保存时会出现';

  @override
  String get syncWhyNotUnwatchable => '无法关注该文件夹';

  @override
  String get syncOwnServer =>
      '在用自己的服务器？把 Syncthing、Nextcloud 或 rsync 任务指向同一个文件夹即可——任何能复制文件的工具都行。';

  @override
  String get syncAddNotebook => '添加笔记本…';

  @override
  String syncWorkingFileTitle(String folder) {
    return '这个笔记本在 $folder 中保存了一个工作文件';
  }

  @override
  String syncWorkingFileBody(String folder) {
    return 'Openote 用这个文件来快速打开笔记本。它不是笔记本身，应该留在这台设备上：$folder 复制它的时候，Openote 可能正在写入它，这可能会损坏笔记本。\n\n把它移出来不会改变你能看到的任何东西。你的笔记仍在 $folder 中，并像现在一样继续同步到你的其他设备。';
  }

  @override
  String syncMoveWorkingFileOut(String folder) {
    return '把工作文件移出 $folder';
  }

  @override
  String get syncWorkingFileDetails =>
      '容器是一个 WAL 模式的 SQLite 数据库。它的 -wal 和 -shm 附属文件与主文件分开复制，因此不同步复制它们的客户端可能产生一个仍能通过 PRAGMA integrity_check 的撕裂数据库（ADR-0006 §2）。移动时会把文件复制到你的工作区，先对 WAL 做检查点，比较两份副本的 SHA-256，然后才删除原文件及其附属文件。.onotebook 文件夹不受影响。';

  @override
  String get syncWorkingFileMoved => '完成——工作文件已回到这台设备，你的笔记仍在同步。';

  @override
  String syncInYourFolder(String folder) {
    return '在你的 $folder 文件夹中';
  }

  @override
  String get syncNoOtherDevice => '还没有其他设备获取它——在那台设备上安装 Openote，然后从同一个文件夹打开它。';

  @override
  String get syncMoveElsewhere => '移到别处';

  @override
  String get syncMirrorsIntro =>
      '镜像在别处保留一份最新副本；备份保留最近十个带日期的快照。两者都是单向的，从不读回，所以可以放心地指向第二个云盘、NAS 或 U 盘，不会有两台设备争抢同一个文件的风险。';

  @override
  String syncBackupKeeps(int count) {
    return '备份 · 保留 $count 份';
  }

  @override
  String get syncMirror => '镜像';

  @override
  String syncMirrorUnreachable(String reason) {
    return '上次尝试时无法访问：$reason';
  }

  @override
  String get syncRemoveCopy => '移除';

  @override
  String get syncAddMirror => '添加镜像…';

  @override
  String get syncAddBackup => '添加备份…';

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
    return '$total 个中有 $bad 个无法访问——请看上方列表。';
  }

  @override
  String get syncRunNow => '立即运行';

  @override
  String get syncUse => '使用';

  @override
  String get syncWhereLives => '这个笔记本存放在哪里';

  @override
  String get syncMeasuring => '正在测量…';

  @override
  String get syncRowNotes => '笔记';

  @override
  String get syncRowLog => '同步记录';

  @override
  String syncMediaIncluded(String size) {
    return '其中包括你复制进来的 $size 视频和录音';
  }

  @override
  String syncStateSyncs(String folder) {
    return '同步记录在你的 $folder 文件夹中，所以这个笔记本会同步到你的其他设备。';
  }

  @override
  String syncStateHalf(String folder) {
    return '笔记文件在你的 $folder 文件夹中，但同步记录不在——所以每次保存都会重新上传却并没有真正同步。用上方的“移到别处”把两者都放好。';
  }

  @override
  String syncStateGit(String remote) {
    return '笔记已推送到 $remote。工作文件有意留在这台设备上——同步记录正是为了避免两台机器共用一个工作文件。';
  }

  @override
  String get syncStateLocal => '两者都只在这台设备上。在上方选择一个文件夹来同步这个笔记本。';

  @override
  String get syncCompacting => '正在压缩…';

  @override
  String get syncReclaimSpace => '回收空间';

  @override
  String get syncCouldNotTidy => '无法整理';

  @override
  String get syncNothingToReclaim => '没有可回收的空间';

  @override
  String syncReclaimed(String size) {
    return '已回收 $size';
  }

  @override
  String get syncFindLeftovers => '查找残留文件…';

  @override
  String get syncConvertingInk => '正在转换手写内容…';

  @override
  String syncShrinkInk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '缩小 $count 页上的手写内容',
    );
    return '$_temp0';
  }

  @override
  String get syncCheckVideos => '查找不再使用的视频…';

  @override
  String get syncStorageUndo => '改回旧的存储方式…';

  @override
  String get syncStorageUpdate => '更新这个笔记本的存储方式…';

  @override
  String get syncStorageUpdated => '完成。这个笔记本现在把工作文件收在这台设备上，你的笔记仍像以前一样在旁边的文件夹里。';

  @override
  String get syncStorageReverted => '完成。这个笔记本已改回旧的存储方式。';

  @override
  String get syncUpdateTitle => '要更新这个笔记本的存储方式吗？';

  @override
  String get syncUpdateBody =>
      'Openote 为每个笔记本保存两样东西：放在笔记本自己文件夹里的笔记，以及一个用来快速打开它们的工作文件。\n\n这一步会把工作文件收到它该在的地方——隐藏起来，只留在这台设备上——并让 Openote 随时可以从你的笔记重新生成它。它会先检查你的笔记是否确实描述了这个笔记本的全部内容，如果不是，就什么也不改并停止。\n\n不变的：每一页、每张图片、绘图、文件和录音，你的回收站，以及与其他设备的共享。\n\n你会失去：Openote 以前每十分钟为每页自动保存的副本。撤销、回收站和你的备份不受影响。\n\n之后你可以在同一个面板里改回来，但那些自动副本除外——它们会永久消失。';

  @override
  String get syncNotNow => '暂不';

  @override
  String get syncUpdateIt => '更新';

  @override
  String get syncUndoTitle => '要改回旧方式吗？';

  @override
  String get syncUndoBody =>
      '这会把笔记本的工作文件放回旧版 Openote 查找它的位置，并把每张图片和绘图的副本放回其中。\n\n你的笔记不会改变。更新时删除的每页自动副本无法恢复——它们是当时删除的，不是现在。';

  @override
  String get syncPutBack => '改回去';

  @override
  String get syncCheckingPictures => '正在检查你的图片…';

  @override
  String get syncTidyPictures => '不再重复保存图片…';

  @override
  String syncPicturesDone(String size, int count) {
    return '完成。已释放 $size，你的 $count 张图片和绘图都安全地保存在这个笔记本自己的文件夹中。';
  }

  @override
  String get syncTidyTitle => '要停止重复保存图片吗？';

  @override
  String get syncTidyBody =>
      '这个笔记本里的每张图片和绘图目前都保存了两份：一份在笔记文件里，另一份在旁边笔记本自己的文件夹里。\n\nOpenote 会删除笔记文件里的那份。笔记本文件夹里的那份会保留——你的笔记指向的是它，同步到其他设备的是它，备份复制的也是它。\n\n它会先检查每张图片，只要有一张不在那个文件夹里，就什么也不改并停止。如果你以后需要第二份副本，Openote 可以再放回去。';

  @override
  String get syncRemoveExtraCopy => '删除多余副本';

  @override
  String get syncNotCreatedYet => '尚未创建';

  @override
  String get syncThisComputer => '这台设备';

  @override
  String get syncOpenContainingFolder => '打开所在文件夹';

  @override
  String get syncLookingThroughNotes => '正在查看你的笔记…';

  @override
  String get syncVideosAllUsed => '这个笔记本里的每个视频都仍在某处使用。没有可释放的空间。';

  @override
  String syncVideosUnused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个没有任何地方引用的视频',
    );
    return '$_temp0';
  }

  @override
  String get syncVideosCaveat =>
      '仍在某页上、在你已删除的项目中、在某页的旧版本中、在模板中，或正在你其他设备上使用的视频都不会动。上个月内添加的视频也一样。删除后无法撤销。';

  @override
  String syncFreed(String size) {
    return '已释放 $size';
  }

  @override
  String syncDeleteVideos(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '删除 $count 个视频（$size）',
    );
    return '$_temp0';
  }

  @override
  String get syncLooking => '正在查找…';

  @override
  String get syncNoLeftovers => '没有找到残留的笔记本文件。';

  @override
  String syncLeftovers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个没有任何地方引用的残留文件',
    );
    return '$_temp0';
  }

  @override
  String get syncSharedFolder => '共享文件夹';

  @override
  String get syncLeftoversCaveat => '共享文件夹中的文件不会动——它们可能属于另一台设备。请打开文件夹自行检查。';

  @override
  String syncReclaimedToast(String size) {
    return '已回收 $size';
  }

  @override
  String syncDeleteLeftovers(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '在这台设备上删除 $count 个（$size）',
    );
    return '$_temp0';
  }

  @override
  String get syncGitPublicKey => '这是密钥的公钥部分。请选择同名但末尾没有“.pub”的文件。';

  @override
  String get syncGitMissing => '这台设备没有安装 Git，所以这里无法使用。只需从 git-scm.com 安装即可。';

  @override
  String get syncGitIntro =>
      '把这个笔记本放在 git 仓库中，并在你工作时推送。你的笔记会放进去；Openote 留在这台设备上的工作文件不会。';

  @override
  String get syncGitSwitch => '用 git 同步这个笔记本';

  @override
  String get syncGitOrExisting => '或使用你已有的仓库';

  @override
  String get syncGitRemoteLabel => '远程地址';

  @override
  String get syncGitRemoteHelper => '留空则只在这台设备上保留历史记录';

  @override
  String get syncGitUsualKey => '使用这台设备的常用密钥';

  @override
  String get syncGitOtherKey => '使用其他密钥…';

  @override
  String get syncGitChange => '更改…';

  @override
  String get syncGitUsualKeyBack => '改回常用密钥';

  @override
  String get syncGitKeyNote => '只有当这些笔记位于一台你用不同于其他工作的用户身份登录的服务器上时才需要。';

  @override
  String get syncGitSyncing => '正在同步…';

  @override
  String get syncGitSyncNow => '立即同步';

  @override
  String syncGitSignedIn(String login) {
    return '已以 $login 身份登录 GitHub。Openote 把令牌保存在这台设备自己的密码存储中，只发送给 GitHub——它从不写入普通文件、笔记本或其仓库。';
  }

  @override
  String get syncGitNoPassword =>
      'Openote 从不询问你的密码：它使用这台设备上已有的 git 以及你为它设置的登录方式。如果推送需要你没有配置的凭据，它会在这里说明，而不是看起来像成功了。';

  @override
  String get syncGhTitle => '把这个笔记本放到 GitHub 上';

  @override
  String get syncGhIntro =>
      'Openote 可以替你创建仓库并推送。它需要先从 GitHub 获取一个令牌——一个页面，只需一次。';

  @override
  String syncGhNoBrowser(String url) {
    return 'Openote 无法打开你的浏览器。请前往 $url 并在那里创建令牌。';
  }

  @override
  String get syncGhConnect => '连接 GitHub';

  @override
  String get syncGhPasteSteps =>
      '在刚打开的页面上滚动到底部，点按“Generate token”，然后复制并粘贴到这里。Openote 只申请了“repo”权限。';

  @override
  String get syncGhPasteLabel => '粘贴你的令牌';

  @override
  String get syncGhChecking => '正在检查…';

  @override
  String get syncGhConnectButton => '连接';

  @override
  String get syncGhRepoName => '仓库名称';

  @override
  String get syncGhPrivate => '保持私密';

  @override
  String get syncGhPrivateYes => '只有你能看到';

  @override
  String get syncGhPublicWarn => '互联网上的任何人都能阅读这些笔记';

  @override
  String get syncGhCreate => '创建并推送';

  @override
  String get syncGhSignOut => '退出登录';

  @override
  String get syncNameSaveFailed => 'Openote 无法保存这个名称。你的笔记不受影响。';

  @override
  String get syncNameLabel => '其他人应如何称呼这台设备？';

  @override
  String get syncNameNote => '你做的更改会显示在这个名称下，所以共享这个笔记本的每个人都能看到它。';

  @override
  String get cloudCaveatGoogleDrive =>
      'Google 云端硬盘按需加载文件。请为笔记本文件夹开启“离线可用”，这样没有网络时你的笔记也能使用。';

  @override
  String get cloudCaveatOneDrive =>
      'OneDrive 按需文件可能只留下占位文件。右键点按笔记本文件夹 ▸“始终保留在此设备上”。';

  @override
  String get cloudCaveatICloud =>
      'iCloud 可能会移除它认为不用的文件。如果一段时间后笔记本看起来是空的，请在访达中打开它的文件夹把它取回来。';

  @override
  String get cloudCaveatDropbox => '如果你使用 Dropbox 智能同步，请把笔记本文件夹设为“本地”。';

  @override
  String get cloudCaveatSelfHosted => '自托管的好选择——所有内容都留在你自己控制的机器上。';

  @override
  String get nbdDifferentFolder => '其他文件夹…';

  @override
  String get nbdMoveFolder => '移到其他文件夹…';

  @override
  String get nbdBackups => '备份副本';

  @override
  String get nbdAdvanced => '高级';

  @override
  String get nbdGitOpenFirst => '打开这个笔记本以设置 git。';

  @override
  String get nbdOnlyHere => '仅在这台设备上';

  @override
  String get nbdOnlyHereHint => '把它放进云盘文件夹，就能在你的其他设备上保持同步。';

  @override
  String nbdDuplicateFailed(String reason) {
    return '无法复制该笔记本：$reason';
  }

  @override
  String get nbdYourCloud => '你的云盘';

  @override
  String nbdRemoveBody(String service) {
    return '它仍保留在 $service 和你的其他设备上，并会显示在“在你的云盘中找到”下，你可以在那里重新打开它。';
  }

  @override
  String get nbdOnlyNotebook => '这是你在这里唯一的笔记本。请先添加另一个。';

  @override
  String get nbdRefuseUnsaved => 'Openote 无法保存你最近的更改，所以笔记本仍在这里。没有删除任何内容。';

  @override
  String nbdRefuseUnsent(String service) {
    return '你最近的更改还没有到达 $service，所以笔记本仍在这里。联网后再试一次。';
  }

  @override
  String get nbdRefuseNotCloud => '这个笔记本不在云盘文件夹中，所以之后将无处可以重新打开它。它仍在这里。';

  @override
  String nbdBinTitle(String title) {
    return '要把“$title”移到回收站吗？';
  }

  @override
  String nbdBinBody(int days) {
    return '它会移到回收站。你可以在 $days 天内恢复它。';
  }

  @override
  String nbdBinBodyShared(int days, String service) {
    return '它会移到这台设备的回收站，你可以在 $days 天内恢复它。在你从回收站中彻底删除（所有地方）之前，它仍保留在 $service 和你的其他设备上。';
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
  String get nbmWhereLooks => 'Openote 在哪里查找笔记本';

  @override
  String get nbmLooksIntro => 'Openote 只在勾选的文件夹中查找。取消勾选只会停止在那里查找，文件夹里的内容不会改变。';

  @override
  String get nbmAddFolder => '添加文件夹…';

  @override
  String get nbmThisComputerOnly => '仅这台设备';

  @override
  String get nbmHidden => '已从侧边栏隐藏';

  @override
  String get nbmCheck => '检查笔记本';

  @override
  String get nbmAdd => '添加笔记本';

  @override
  String get nbmNewEmpty => '新建空白笔记本';

  @override
  String get nbmOpenFolder => '从文件夹打开…';

  @override
  String get nbmImportFrom => '导入自';

  @override
  String get nbmKeepLargest => '最大的，保留这个';

  @override
  String get nbmOpenNow => '当前已打开';

  @override
  String get settingsNotebooks => '笔记本与同步';

  @override
  String get settingsNotebooksHint => '每个笔记本存放在哪里，以及如何同步。';

  @override
  String get navNotebooksHeader => '笔记本';

  @override
  String get navNotebookDetails => '同步与存储…';

  @override
  String get navHideNotebook => '隐藏笔记本';

  @override
  String get navShowNotebook => '显示笔记本';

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
  String get navNotebooksPlace => '笔记本…';

  @override
  String get navRevealHidden => '显示隐藏的笔记本';

  @override
  String get navTuckHidden => '再次隐藏隐藏的笔记本';

  @override
  String get navHidePages => '收起导航栏';

  @override
  String get navShowPages => '显示页面';

  @override
  String get nbmDragToReorder => '拖动以更改顺序';

  @override
  String get nbdSpaceTitle => '文件和空间';

  @override
  String nbdSpaceTotal(String size) {
    return '共 $size';
  }

  @override
  String get nbdPartFiles => '图片、PDF 和文件';

  @override
  String get nbdPartVideos => '视频和录音';

  @override
  String get nbdPartChanges => '每次更改，用于历史记录和同步';

  @override
  String get nbdPartPages => '页面，可随时打开';

  @override
  String get nbdSpaceKeep => '这些都是笔记本的一部分。手动删除其中任何部分都会丢失笔记。';

  @override
  String nbdHalfSynced(String folder) {
    return '此笔记本只有一部分在 $folder 中，因此没有同步。将它移到其他文件夹即可解决。';
  }

  @override
  String get nbdTidyUp => '整理';

  @override
  String get nbdBackupsIntro =>
      '镜像是放在别处的一份最新副本；备份会保留最近十份带日期的副本。Openote 只向其中写入，从不读取。';

  @override
  String get nbdServerHeading => '你自己的服务器';

  @override
  String get nbdOwnServer =>
      '将 Syncthing、Nextcloud 或 rsync 指向笔记本的文件夹。任何能复制文件的工具都可以。';

  @override
  String get nbdLocations => '确切位置';

  @override
  String get nbdLocFile => '笔记本文件';

  @override
  String get nbdLocFolder => '更改、图片和文件';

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
    return '整个页面组，共 $count 页';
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
  String get expSave => '选择保存位置…';

  @override
  String get expNothing => '这里没有可导出的内容。';

  @override
  String expLockedOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个设有密码的页面因已锁定而未包含在内。',
    );
    return '$_temp0';
  }

  @override
  String get expMissing => '部分图片或文件仍在从云端传输，因此副本中没有它们。';

  @override
  String expWorking(int done, int total) {
    return '正在导出… 第 $done 页，共 $total 页';
  }

  @override
  String get navMenuExport => '导出…';

  @override
  String get nbmOpenCopy => '打开 Openote 文件…';

  @override
  String copyArrived(String title) {
    return '已将“$title”作为新笔记本打开。';
  }

  @override
  String get copyUnreadable => '这不是 Openote 文件，或文件已损坏。未添加任何内容。';

  @override
  String get copyNewer => '该文件由较新版本的 Openote 创建。请更新 Openote 后再打开。';

  @override
  String get copyEmpty => '该文件中没有页面。未添加任何内容。';
}
