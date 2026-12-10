import 'dart:async';
import 'dart:math' as math;

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:plan/domain/entities/plan_block_item.dart';
import 'package:plan/domain/entities/plan_block_section.dart';
import 'package:plan/domain/entities/plan_outcome.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/domain/entities/submissions_entry.dart';
import 'package:plan/domain/services/plan_lawyer_contacts.dart';
import 'package:plan/domain/services/plan_links.dart';
import 'package:plan/presentation/bloc/plan_bloc.dart';
import 'package:plan/presentation/plan_block_icons.dart';
import 'package:plan/router/plan_router.dart';
import 'package:reference/reference.dart';
import 'package:ui_kit/ui_kit.dart';

/// S8 (SPEC AG-0015): план с документами, план без документов (S8-wait)
/// и `stop` (S8-stop). Слои плана — плашка «план устарел», резюме,
/// предупреждения, допущения, основные шаги «Шаг 1…N» подряд (D73),
/// разделы спецблоков `BlockSection` (AG-0044), кнопка «Добавить (другой)
/// спецблок» с шитом `BlockSheet` (AG-0051, D85), «Мои подачи»; пустой
/// слой не рисуется вместе с заголовком. Подсказка о способе подачи — над
/// первым шагом своего адресата в каждой группе.
///
/// Загрузка — скелет плана; ошибка — как S6-err (⏳ Q34). Системная «назад» —
/// к делу, как «Назад» в шапке: на S6 и S7 закончившегося хода не возвращаются.
///
/// S8 в архиве (D72, D79, SPEC AG-0046 §4) — прежний план только для чтения:
/// шапка «Прежний план» · «{дата} · архив», плашка с «Открыть» (нет текущего
/// плана в журнале — без «Открыть»), липкая «К текущему плану»; без «Ситуация изменилась», «Скачать все», «Это не
/// так», отметки подачи и «Мои подачи»; документы без статусов. «Назад» —
/// на S10.
///
/// Шаг спецблока (D74, AG-0038) — бейдж «ПОДАТЬ ДО» у срока взыскателя,
/// плашки юриста и госпошлины, чек-лист, «Открыть сайт» ([links]), выбор
/// «или». План `no_action` без шагов — «Действий не требуется»: галочка,
/// суть, «Добавить спецблок» при «Возбуждено» (D85) и «Ситуация изменилась»
/// secondary, без резюме и «Скачать все».
///
/// Справка клиента в шаге (D82, SPEC AG-0047) — инструкция плашкой
/// `InfoBanner` или кнопкой `HowToRow` с шитом (цитата «Скопировать» —
/// в буфер и тост), ссылки с условием строками `SiteRow`, плашки банка.
/// «Обратиться к юристу» — в плашке юриста и на S8-stop — один шит
/// с Telegram и Max клиента; не открылось — тост, шит открыт. Справка
/// работает и в режиме только чтения (§9).
///
/// «Административный иск» (D83, SPEC AG-0047 §4, §6): предупреждение блока
/// `AlertCard` neutral первым в разделе, «Сначала подать жалобы» —
/// прокрутка к основному шагу с жалобой (только чтение — без кнопки);
/// срок прошёл — пилюля «Срок подачи прошёл» и ходатайство с подписью;
/// PDF шага — `GuideFileRow` в четырёх состояниях.
class PlanView extends StatefulWidget {
  const PlanView({
    required this.router,
    required this.links,
    required this.lawyer,
    super.key,
  });

  final PlanRouter router;

  /// «Открыть сайт» в шаге — экран адресов не знает.
  final PlanLinks links;

  /// Контакты юриста клиента — шит «Обратиться к юристу».
  final PlanLawyerContacts lawyer;

  @override
  State<PlanView> createState() => _PlanViewState();
}

class _PlanViewState extends State<PlanView>
    with AddEventStateful<PlanView, PlanBloc, PlanEvent> {
  static const Duration _scrollDuration = Duration(milliseconds: 300);

  /// Липкая панель: тосты скачивания встают над ней.
  final GlobalKey _actionsKey = GlobalKey();

  /// Разделы блоков по `blockId` — «Перейти к блоку» в блок в плане
  /// прокручивает к шапке раздела (AG-0044).
  final Map<String, GlobalKey> _sectionKeys = {};

  /// Основные шаги по исходному `n` — «Сначала подать жалобы» (D83).
  final Map<int, GlobalKey> _stepKeys = {};

  /// Мессенджер юриста открывается: повторное нажатие, пока `launchUrl`
  /// не вернулся, не открывает чат второй раз (ревью AG-0047).
  bool _isOpeningLawyer = false;

  GlobalKey _sectionKey(String blockId) =>
      _sectionKeys.putIfAbsent(blockId, GlobalKey.new);

  GlobalKey _stepKey(int planNumber) =>
      _stepKeys.putIfAbsent(planNumber, GlobalKey.new);

  /// Раздел мог только что раскрыться — его место известно в следующем
  /// кадре. Шапка встаёт к верху области прокрутки, под шапку экрана.
  /// Раздел уже был раскрыт — блок не эмитит и кадр никто не просит:
  /// запрашиваем сами, иначе прокрутка ждёт следующего касания (ревью).
  void _scrollTo(GlobalKey? Function() key) => WidgetsBinding.instance
    ..addPostFrameCallback((_) {
      final target = key()?.currentContext;
      if (!mounted || target == null || !target.mounted) return;

      unawaited(
        Scrollable.ensureVisible(
          target,
          duration: _scrollDuration,
          curve: Curves.easeOut,
        ),
      );
    })
    ..ensureVisualUpdate();

  void _onCommand(BuildContext context, PlanCommand command) {
    final router = widget.router;

    switch (command) {
      case PlanOpenCaseCommand():
        router.openCase(context);
      case PlanCloseCommand():
        router.back(context);
      case PlanOpenCurrentCommand(:final turnId):
        router.openCurrentPlan(context, turnId: turnId);
      case final PlanOpenDocumentCommand open:
        unawaited(_openDocument(context, open));
      case PlanOpenSubmissionEditCommand(:final submission, :final item):
        unawaited(_editSubmission(context, submission, item));
      case PlanOpenSubmissionsCommand(:final caseTitle):
        unawaited(_openSubmissions(context, caseTitle));
      case PlanEditSituationCommand(
        :final caseTitle,
        :final disputedAssumption,
        :final enforcementStatus,
      ):
        router.editSituation(
          context,
          caseTitle: caseTitle,
          disputedAssumption: disputedAssumption,
          enforcementStatus: enforcementStatus,
        );
      case PlanSwitchStatusCommand(:final caseTitle, :final status):
        unawaited(_switchStatus(context, caseTitle: caseTitle, status: status));
      case PlanFindLawyerCommand():
        unawaited(_showLawyerSheet(context));
      case PlanShowBlocksCommand(:final items):
        unawaited(_showBlocks(context, items));
      case PlanOpenBlockCommand(:final blockId, :final isRestart, :final ask):
        router.openBlock(
          context,
          blockId: blockId,
          isRestart: isRestart,
          ask: ask,
        );
      case PlanUpdateBlockCommand(:final blockId, :final replyKey):
        router.updateBlock(context, blockId: blockId, replyKey: replyKey);
      case PlanScrollToBlockCommand(:final blockId):
        _scrollTo(() => _sectionKeys[blockId]);
      case PlanScrollToStepCommand(:final planNumber):
        _scrollTo(() => _stepKeys[planNumber]);
      case final PlanShowIncompleteSheetCommand sheet:
        unawaited(_showIncompleteSheet(context, sheet));
      case final PlanDownloadToastCommand toast:
        _toastOf(context, toast).show(
          context,
          position: ToastPosition.bottom,
          bottomOffset: _actionsKey.currentContext?.size?.height ?? 0,
        );
    }
  }

  /// S9 поверх S8: позиция прокрутки сохраняется сама. Вернулись
  /// с изменениями — план перечитывается без скелета (D61).
  Future<void> _openDocument(
    BuildContext context,
    PlanOpenDocumentCommand open,
  ) async {
    final changed = await widget.router.openDocument(
      context,
      templateId: open.templateId,
      stepNumber: open.stepNumber,
      stepTitle: open.stepTitle,
      deadline: open.deadline,
      planCreatedAt: open.planCreatedAt,
    );
    if (mounted && changed) add(const PlanRefreshRequested());
  }

  /// «Пришёл ответ» при поданном документе — правка подачи (D73). Сохранили
  /// ответ — план перечитывается: отписка делает его устаревшим (D63).
  Future<void> _editSubmission(
    BuildContext context,
    Submission submission,
    CatalogItem item,
  ) async {
    final changed = await widget.router.editSubmission(
      context,
      submission: submission,
      item: item,
    );
    if (mounted && changed) add(const PlanRefreshRequested());
  }

  /// Смена статуса (D84): «Сменить» — анкета готового дела. Вернулись —
  /// план перечитывается: патч мог уйти, и план устарел (D73).
  Future<void> _switchStatus(
    BuildContext context, {
    required String caseTitle,
    required EnforcementStatus status,
  }) async {
    final router = widget.router;
    final isConfirmed = await router.confirmStatusChange(context);
    if (!isConfirmed || !context.mounted) return;

    await router.openCaseIntake(context, caseTitle: caseTitle, status: status);
    if (mounted) add(const PlanRefreshRequested());
  }

  Future<void> _openSubmissions(BuildContext context, String caseTitle) async {
    final changed = await widget.router.openSubmissions(
      context,
      caseTitle: caseTitle,
    );
    if (mounted && changed) add(const PlanRefreshRequested());
  }

  /// Шит «Что ещё можно сделать» (AG-0051, SPEC §3): не начатые, затем
  /// закрытые блоки. Выбрали строку — вопросы блока через блок; закрыли
  /// без выбора — ничего.
  Future<void> _showBlocks(
    BuildContext context,
    List<PlanBlockItem> items,
  ) async {
    final locale = context.locale;
    final blockId = await BlockSheet<String>(
      title: locale.planBlocksTitle,
      items: <BlockSheetItem<String>>[
        for (final block in items)
          BlockSheetItem<String>(
            value: block.blockId,
            title: block.title,
            subtitle: _blockSubtitle(block),
            isClosed: block.state == PlanBlockState.closed,
          ),
      ],
      closeSemanticsLabel: locale.kitA11yClose,
    ).show(context);
    if (mounted && blockId != null) add(PlanBlockTapped(blockId));
  }

  /// Шит «Обратиться к юристу» (SPEC AG-0047 §5): контакты строками,
  /// «Написать в Telegram» и «Написать в Max». Открылось — шит закрывается;
  /// нет — тост, шит остаётся: контакт виден строкой.
  Future<void> _showLawyerSheet(BuildContext context) {
    final locale = context.locale;
    final lawyer = widget.lawyer;

    return SheetFrame.show<void>(
      context,
      builder: (sheetContext) {
        return ActionSheet(
          title: locale.planLawyerSheetTitle,
          primaryLabel: locale.planLawyerWriteTelegram,
          onPrimary: () => unawaited(
            _openLawyer(
              sheetContext,
              PlanLawyerChannel.telegram,
              locale.planLawyerTelegram,
            ),
          ),
          secondaryLabel: locale.planLawyerWriteMax,
          onSecondary: () => unawaited(
            _openLawyer(
              sheetContext,
              PlanLawyerChannel.max,
              locale.planLawyerMax,
            ),
          ),
          onClose: () => Navigator.of(sheetContext).pop(),
          closeSemanticsLabel: locale.kitA11yClose,
          child: GlassPanel(
            padding: _sheetListPadding,
            child: Column(
              children: <Widget>[
                DocRow(
                  icon: AlgIcons.send,
                  title: locale.planLawyerTelegram,
                  caption: lawyer.contactOf(PlanLawyerChannel.telegram),
                ),
                DocRow(
                  icon: AlgIcons.chat,
                  title: locale.planLawyerMax,
                  caption: lawyer.contactOf(PlanLawyerChannel.max),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Открыть чат юриста из шита: открылось — шит закрывается, нет — тост
  /// поверх шита. Пока открывается — повторные нажатия не считаются.
  Future<void> _openLawyer(
    BuildContext sheetContext,
    PlanLawyerChannel channel,
    String name,
  ) async {
    if (_isOpeningLawyer) return;
    _isOpeningLawyer = true;
    final bool isOpened;
    try {
      isOpened = await widget.lawyer.open(channel);
    } finally {
      _isOpeningLawyer = false;
    }
    if (!sheetContext.mounted) return;
    if (isOpened) {
      Navigator.of(sheetContext).pop();

      return;
    }
    Toast(
      icon: AlgIcons.error,
      text: sheetContext.locale.planLawyerOpenFailed(name),
    ).show(sheetContext);
  }

  /// Шит пошаговой инструкции клиента (SPEC AG-0047 §3): «Скопировать» —
  /// текст без ёлочек в буфер и тост; «Открыть сайт …» — сайт инструкции,
  /// шит остаётся.
  Future<void> _showHowTo(BuildContext context, PlanHowToItem howTo) {
    final locale = context.locale;
    final link = howTo.link;
    final site = link == null ? null : _Step.linkLabel(locale, link);

    return HowToSheet(
      steps: <HowToSheetStep>[
        for (final step in howTo.steps)
          HowToSheetStep(
            text: step.text,
            quote: switch (step.quote) {
              final quote? => Builder(
                builder: (quoteContext) => CopyQuote(
                  text: quote.display,
                  copyLabel: locale.planQuoteCopy,
                  copiedLabel: locale.planQuoteCopied,
                  onCopy: () {
                    unawaited(
                      Clipboard.setData(ClipboardData(text: quote.copy)),
                    );
                    Toast(
                      icon: AlgIcons.checkCircle,
                      text: locale.planQuoteCopiedToast,
                    ).show(quoteContext);
                  },
                ),
              ),
              null => null,
            },
          ),
      ],
      note: howTo.note,
      actionLabel: site == null ? null : locale.planHowToOpenSite(site),
      onAction: link == null || site == null
          ? null
          : () => unawaited(widget.links.open(link)),
    ).show(
      context,
      title: locale.planHowToSheetTitle,
      subtitle: howTo.subtitle,
      closeSemanticsLabel: locale.kitA11yClose,
    );
  }

  /// Sheet «Готово N из M» (макет AG-0017, кадр 2): закрыли — ничего.
  Future<void> _showIncompleteSheet(
    BuildContext context,
    PlanShowIncompleteSheetCommand sheet,
  ) async {
    final locale = context.locale;
    final missing = sheet.missing;

    final action = await ActionSheet(
      title: locale.planDownloadSheetTitle(
        sheet.ready,
        sheet.ready + missing.length,
      ),
      message: locale.planDownloadSheetMessage(missing.length),
      primaryLabel: locale.planDownloadReady,
      primaryIcon: AlgIcons.download,
      secondaryLabel: locale.planDownloadFillIn,
      closeSemanticsLabel: locale.kitA11yClose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SectionCaps(title: locale.planDownloadSheetCaps),
          const SizedBox(height: _sheetCapsGap),
          GlassPanel(
            padding: _sheetListPadding,
            child: Column(
              children: <Widget>[
                for (final document in missing)
                  DocRow.missing(
                    title: document.title,
                    statusLabel: locale.planDocMissing,
                  ),
              ],
            ),
          ),
        ],
      ),
    ).show(context);
    if (!mounted) return;

    switch (action) {
      case ActionSheetAction.primary:
        add(
          PlanDownloadRequested(
            PlanDownloadAll(archiveName: sheet.archiveName),
          ),
        );
      case ActionSheetAction.secondary:
        add(const PlanFillMissingTapped());
      case null:
        break;
    }
  }

  static const double _sheetCapsGap = 6;
  static const EdgeInsets _sheetListPadding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 2,
  );

  /// Тосты скачивания — `neutral` (кит SPEC §4), иконки из макета AG-0017.
  Toast _toastOf(BuildContext context, PlanDownloadToastCommand toast) {
    final locale = context.locale;

    return switch (toast) {
      PlanDownloadDoneToast(:final count) => Toast(
        icon: AlgIcons.checkCircle,
        text: locale.planDownloadDone(count),
      ),
      PlanDownloadPartialToast(:final saved, :final attempted, :final failed) =>
        Toast(
          icon: AlgIcons.error,
          text: locale.planDownloadPartial(saved, attempted, failed.title),
          actionLabel: locale.planDownloadOpen,
          onAction: () => add(PlanDocumentTapped(failed.templateId)),
        ),
      PlanDownloadFailedToast(:final archiveName) => Toast(
        icon: AlgIcons.cloudOff,
        text: locale.planDownloadFailed,
        actionLabel: locale.commonRetry,
        onAction: () => add(
          PlanDownloadRequested(PlanDownloadAll(archiveName: archiveName)),
        ),
      ),
      PlanDocumentDownloadedToast() => Toast(
        icon: AlgIcons.checkCircle,
        text: locale.planDocumentDownloaded,
      ),
      PlanDocumentMissingFieldsToast(:final templateId) => Toast(
        icon: AlgIcons.editNote,
        text: locale.planDocumentMissingFields,
        actionLabel: locale.planDownloadOpen,
        onAction: () => add(PlanDocumentTapped(templateId)),
      ),
      PlanDocumentDownloadFailedToast(:final templateId) => Toast(
        icon: AlgIcons.cloudOff,
        text: locale.planDocumentDownloadFailed,
        actionLabel: locale.commonRetry,
        onAction: () =>
            add(PlanDownloadRequested(PlanDownloadDocument(templateId))),
      ),
    };
  }

  @override
  Widget build(BuildContext context) =>
      UiCommandsConsumer<PlanBloc, PlanCommand>(
        listener: _onCommand,
        child: BlocBuilder<PlanBloc, PlanState>(
          builder: (context, state) => PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) add(const PlanBackTapped());
            },
            child: Scaffold(
              body: switch ((state.phase, state.data, state.stop)) {
                (PlanScreenPhase.plan, final data?, _) => _PlanContent(
                  data: data,
                  download: state.download,
                  hasReady: state.bundle?.hasReady ?? false,
                  actionsKey: _actionsKey,
                  sectionKey: _sectionKey,
                  stepKey: _stepKey,
                  isSectionExpanded: state.isSectionExpanded,
                  guideOf: state.guideOf,
                  onOpenLink: (link) => unawaited(widget.links.open(link)),
                  onOpenHowTo: (howTo) => unawaited(_showHowTo(context, howTo)),
                  onEvent: add,
                ),
                (PlanScreenPhase.noAction, final data?, _) => _NoActionContent(
                  data: data,
                  onEvent: add,
                ),
                (PlanScreenPhase.stop, _, final stop?) => _StopContent(
                  stop: stop,
                  onEvent: add,
                ),
                (PlanScreenPhase.error, _, _) => _PlanError(
                  canRetry: state.canRetry,
                  onEvent: add,
                ),
                _ => const _PlanLoading(),
              },
            ),
          ),
        ),
      );
}

/// Ход, дело и каталог грузятся — скелет будущего плана (D52).
class _PlanLoading extends StatelessWidget {
  const _PlanLoading();

  @override
  Widget build(BuildContext context) => const SafeArea(
    child: SingleChildScrollView(
      padding: AlgLayout.scrollPadding,
      child: PlanSkeleton(),
    ),
  );
}

/// Не загрузилось — тексты S6-err (⏳ Q34). `404` хода или дела — без повтора.
class _PlanError extends StatelessWidget {
  const _PlanError({required this.canRetry, required this.onEvent});

  final bool canRetry;
  final ValueChanged<PlanEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          child: EmptyState(
            illustration: EmptyKind.offline,
            title: locale.turnErrorTitle,
            text: locale.turnErrorText,
            actionLabel: canRetry ? locale.commonRetry : locale.turnBackToCase,
            onAction: () => onEvent(
              canRetry ? const PlanRequested() : const PlanBackTapped(),
            ),
            secondaryLabel: canRetry ? locale.turnBackToCase : null,
            onSecondary: canRetry
                ? () => onEvent(const PlanBackTapped())
                : null,
          ),
        ),
      ),
    );
  }
}

/// S8 и S8-wait: одни компоненты, разное наполнение и липкая панель.
class _PlanContent extends StatelessWidget {
  const _PlanContent({
    required this.data,
    required this.download,
    required this.hasReady,
    required this.actionsKey,
    required this.sectionKey,
    required this.stepKey,
    required this.isSectionExpanded,
    required this.guideOf,
    required this.onOpenLink,
    required this.onOpenHowTo,
    required this.onEvent,
  });

  final PlanScreenData data;

  /// Что сейчас скачивается; `null` — ничего.
  final PlanDownloadTarget? download;

  /// В комплекте шагов без условия есть готовые — «Скачать все» видна.
  final bool hasReady;
  final GlobalKey actionsKey;

  /// Ключ раздела блока — прокрутка к нему.
  final GlobalKey Function(String blockId) sectionKey;

  /// Ключ основного шага по исходному `n` — «Сначала подать жалобы».
  final GlobalKey Function(int planNumber) stepKey;

  /// Раскрыт ли раздел: выбор пользователя или правило по умолчанию.
  final bool Function(PlanBlockSection section) isSectionExpanded;

  /// Состояние PDF-инструкции шага по `guideId` (D83).
  final PlanGuideStatus Function(String guideId) guideOf;
  final ValueChanged<StepLink> onOpenLink;
  final ValueChanged<PlanHowToItem> onOpenHowTo;
  final ValueChanged<PlanEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final date = AppDateFormat.dayMonth(
      data.createdAt,
      Localizations.localeOf(context),
    );
    final archive = data.archive;
    // «Это не так» запустил бы новый ход: у завершённого дела (Д-111)
    // и у прежней версии (D72) его нет.
    final isReadOnly = data.isArchived || archive != null;
    // Группа шагов — основные или раздел: подсказки о подаче над шагом.
    List<Widget> stepWidgets(List<PlanStepItem> steps, {bool isMain = false}) =>
        <Widget>[
          for (final step in steps) ...<Widget>[
            for (final hint in step.submitHints) _SubmitHint(hint),
            _Step(
              // Основной шаг — цель «Сначала подать жалобы» (D83).
              key: isMain ? stepKey(step.planNumber) : null,
              step: step,
              isReadOnly: isReadOnly,
              download: download,
              guide: switch (step.guideId) {
                final guideId? => guideOf(guideId),
                null => null,
              },
              onOpenLink: onOpenLink,
              onOpenHowTo: onOpenHowTo,
              onEvent: onEvent,
            ),
          ],
        ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _PlanHeader(data: data, onEvent: onEvent),
        Expanded(
          child: SingleChildScrollView(
            padding: AlgLayout.scrollPadding.copyWith(
              bottom: AlgLayout.screenGap,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (archive != null)
                  _ArchiveBanner(
                    archive: archive,
                    date: date,
                    onOpen: () => onEvent(const PlanToCurrentTapped()),
                  ),
                // Д-111 (а): тот же баннер, что на S3.
                if (data.archivedAt case final archivedAt?)
                  _CaseArchivedBanner(archivedAt: archivedAt),
                // План устарел (D73): как на S3 — «Обновить план» → S5.
                if (data.staleSince case final staleSince? when !isReadOnly)
                  InfoBanner(
                    icon: AlgIcons.info,
                    text: locale.planStaleBanner(
                      AppDateFormat.dayMonth(
                        staleSince.toLocal(),
                        Localizations.localeOf(context),
                      ),
                    ),
                    actionLabel: locale.planStaleBannerAction,
                    onAction: () => onEvent(const PlanSituationChangedTapped()),
                  ),
                _Summary(data: data),
                if (data.warnings.isNotEmpty) ...<Widget>[
                  SectionCaps(title: locale.planWarningsTitle),
                  WarningCard(items: data.warnings),
                ],
                if (data.assumptions.isNotEmpty) ...<Widget>[
                  SectionCaps(title: locale.planAssumptionsTitle),
                  for (final assumption in data.assumptions)
                    InfoBanner(
                      icon: AlgIcons.help,
                      text: assumption,
                      tone: BannerTone.surface,
                      actionLabel: isReadOnly
                          ? null
                          : locale.planAssumptionWrong,
                      onAction: isReadOnly
                          ? null
                          : () =>
                                onEvent(PlanAssumptionWrongTapped(assumption)),
                    ),
                ],
                if (data.mainSteps.isNotEmpty) ...<Widget>[
                  SectionCaps(
                    title: locale.planStepsCaps,
                    count: data.mainSteps.length,
                  ),
                  ...stepWidgets(data.mainSteps, isMain: true),
                ],
                // Разделы блоков — по первому шагу блока (AG-0044).
                for (final section in data.sections)
                  BlockSection(
                    key: sectionKey(section.blockId),
                    icon: PlanBlockIcons.of(section.blockId),
                    title: section.title,
                    caption: _sectionCaption(context, section),
                    tone: switch (section.caption.kind) {
                      PlanSectionCaptionKind.overdue => BlockSectionTone.error,
                      PlanSectionCaptionKind.done => BlockSectionTone.success,
                      _ => BlockSectionTone.normal,
                    },
                    isExpanded: isSectionExpanded(section),
                    onToggle: () =>
                        onEvent(PlanBlockSectionToggled(section.blockId)),
                    children: <Widget>[
                      for (final warning in section.warnings)
                        _BlockWarning(warning: warning, onEvent: onEvent),
                      ...stepWidgets(section.steps),
                    ],
                  ),
                // Шит спецблоков — после разделов, перед «Мои подачи»
                // (AG-0051, D85); строк нет — кнопки нет.
                if (data.blocks.isNotEmpty)
                  _AddBlockButton(
                    hasSections: data.sections.isNotEmpty,
                    onEvent: onEvent,
                  ),
                if (data.submissionsEntry case final entry?)
                  _SubmissionsEntry(
                    entry: entry,
                    onTap: () => onEvent(const PlanSubmissionsTapped()),
                  ),
              ].divider(const SizedBox(height: AlgLayout.screenGap)),
            ),
          ),
        ),
        KeyedSubtree(
          key: actionsKey,
          child: _PlanActions(
            archive: archive,
            isArchived: data.isArchived,
            hasDocuments: data.hasDocuments,
            hasReady: hasReady,
            download: download,
            archiveName: locale.planArchiveName(
              AppDateFormat.date(
                data.createdAt,
                Localizations.localeOf(context),
              ),
            ),
            onEvent: onEvent,
          ),
        ),
      ],
    );
  }
}

/// Шапка S8: «{алгоритм}» · «{дело} · план от {дата}»; прежний план —
/// «Прежний план» · «{дата} · архив» (D79).
class _PlanHeader extends StatelessWidget {
  const _PlanHeader({required this.data, required this.onEvent});

  final PlanScreenData data;
  final ValueChanged<PlanEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final title = _algorithmTitle(context, data.algorithm);
    final date = AppDateFormat.dayMonth(
      data.createdAt,
      Localizations.localeOf(context),
    );
    final archive = data.archive;

    return SafeArea(
      bottom: false,
      // Незнакомый алгоритм — названия нет: заголовком встаёт дело.
      child: archive != null
          ? ScreenHeader(
              title: locale.planArchiveTitle,
              subtitle: locale.planArchiveSubtitle(date),
              onLeadingTap: () => onEvent(const PlanBackTapped()),
            )
          : ScreenHeader(
              title: title ?? data.caseTitle,
              subtitle: title == null
                  ? locale.planSubtitleNoAlgorithm(date)
                  : locale.planSubtitle(data.caseTitle, date),
              onLeadingTap: () => onEvent(const PlanBackTapped()),
            ),
    );
  }

  static String? _algorithmTitle(
    BuildContext context,
    PlanAlgorithm algorithm,
  ) {
    final locale = context.locale;

    return switch (algorithm) {
      PlanAlgorithm.base => locale.planAlgorithmBase,
      PlanAlgorithm.notOpened => locale.planAlgorithmNotOpened,
      PlanAlgorithm.closedWithDebt => locale.planAlgorithmClosedWithDebt,
      PlanAlgorithm.hiddenIncome => locale.planAlgorithmHiddenIncome,
      PlanAlgorithm.search => locale.planAlgorithmSearch,
      PlanAlgorithm.reopen => locale.planAlgorithmReopen,
      // «Действий не требуется» — заголовок в теле экрана, не в шапке (П9).
      PlanAlgorithm.noAction || PlanAlgorithm.unknown => null,
    };
  }
}

/// Дело завершено — тот же баннер, что на S3 (Д-111 (а)).
class _CaseArchivedBanner extends StatelessWidget {
  const _CaseArchivedBanner({required this.archivedAt});

  final DateTime archivedAt;

  @override
  Widget build(BuildContext context) => InfoBanner(
    icon: AlgIcons.taskAlt,
    tone: BannerTone.surface,
    text: context.locale.casesArchivedBanner(
      AppDateFormat.dayMonth(
        archivedAt.toLocal(),
        Localizations.localeOf(context),
      ),
    ),
  );
}

/// «Действий не требуется» (D74, макет AG-0035, П9): план закрыт целиком —
/// галочка и суть по центру, одна «Ситуация изменилась» secondary: ничего
/// не торопит. Без резюме, предупреждений и «Скачать все». Под сутью —
/// «Добавить спецблок», если есть строки шита (AG-0051, SPEC §4): на
/// практике при «Возбуждено»; разделов на П9 нет.
///
/// Завершённое дело — баннер и без кнопки (Д-111); прежняя версия — шапка
/// и баннер архива, «К текущему плану» (D72).
class _NoActionContent extends StatelessWidget {
  const _NoActionContent({required this.data, required this.onEvent});

  static final EdgeInsets _scrollPadding = AlgLayout.scrollPadding.copyWith(
    bottom: AlgLayout.screenGap,
  );

  final PlanScreenData data;
  final ValueChanged<PlanEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final archive = data.archive;
    final date = AppDateFormat.dayMonth(
      data.createdAt,
      Localizations.localeOf(context),
    );
    final action = switch ((archive, data.isArchived)) {
      (final PlanVersionArchive version, _) =>
        version.currentTurnId == null
            ? null
            : AppButton(
                label: locale.planArchiveToCurrent,
                onTap: () => onEvent(const PlanToCurrentTapped()),
                variant: ButtonVariant.secondary,
                size: ButtonSize.md50,
              ),
      (null, true) => null,
      (null, false) => AppButton(
        label: locale.planSituationChanged,
        onTap: () => onEvent(const PlanSituationChangedTapped()),
        variant: ButtonVariant.secondary,
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _PlanHeader(data: data, onEvent: onEvent),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: _scrollPadding,
              child: ConstrainedBox(
                // Ровно высота окна прокрутки: короткое содержимое стоит по
                // центру и не прокручивается.
                constraints: BoxConstraints(
                  minHeight: math.max(
                    0,
                    constraints.maxHeight - _scrollPadding.vertical,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (archive != null)
                      _ArchiveBanner(
                        archive: archive,
                        date: date,
                        onOpen: () => onEvent(const PlanToCurrentTapped()),
                      ),
                    if (data.archivedAt case final archivedAt?)
                      _CaseArchivedBanner(archivedAt: archivedAt),
                    CalmState(
                      title: locale.planNoActionTitle,
                      text: data.summary.isEmpty ? null : data.summary,
                    ),
                    if (data.blocks.isNotEmpty)
                      _AddBlockButton(hasSections: false, onEvent: onEvent),
                  ].divider(const SizedBox(height: AlgLayout.screenGap)),
                ),
              ),
            ),
          ),
        ),
        if (action != null) StickyActionBar(action: action),
      ],
    );
  }
}

/// Резюме и три метрики. «—» — числа нет; ближайший срок — акцентом.
class _Summary extends StatelessWidget {
  const _Summary({required this.data});

  final PlanScreenData data;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final deadline = data.nearestDeadline;
    final documents = data.hasDocuments ? data.documentCount : 0;

    return SummaryCard(
      text: data.summary,
      metrics: <MetricItem>[
        MetricItem(
          value: '${data.stepCount}',
          label: locale.planMetricSteps(data.stepCount),
        ),
        MetricItem(
          value: data.hasDocuments ? '$documents' : locale.planMetricNone,
          label: locale.planMetricDocuments(documents),
          isMuted: !data.hasDocuments,
        ),
        MetricItem(
          value: deadline == null
              ? locale.planMetricNone
              : AppDateFormat.dayMonthShort(
                  deadline,
                  Localizations.localeOf(context),
                ),
          label: data.hasDocuments
              ? locale.planMetricNearestDeadline
              : locale.planMetricResponseDeadline,
          isAccent: deadline != null,
          isMuted: deadline == null,
        ),
      ],
    );
  }
}

/// Шаг «Шаг N»: `wait` — с бейджем срока, ветка — с плашкой условия
/// и «Пришёл ответ» (D73). План без `wait` и `condition` — те же карточки
/// без бейджей и плашек.
class _Step extends StatelessWidget {
  const _Step({
    required this.step,
    required this.isReadOnly,
    required this.download,
    required this.guide,
    required this.onOpenLink,
    required this.onOpenHowTo,
    required this.onEvent,
    super.key,
  });

  final PlanStepItem step;

  /// Завершённое дело или прежняя версия — без «Пришёл ответ».
  final bool isReadOnly;
  final PlanDownloadTarget? download;

  /// PDF шага (D83); `null` — у шага его нет.
  final PlanGuideStatus? guide;
  final ValueChanged<StepLink> onOpenLink;
  final ValueChanged<PlanHowToItem> onOpenHowTo;
  final ValueChanged<PlanEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final dueDate = step.dueDate;
    final instruction = step.instruction;
    final howTo = step.howTo;
    final appLocale = Localizations.localeOf(context);
    final replyTarget = isReadOnly ? null : step.replyTarget;
    final goToBlock = isReadOnly ? null : step.goToBlock;
    // Слот действия один: смена статуса старше «Пришёл ответ» (D84).
    final statusSwitch = isReadOnly ? null : step.statusSwitch;
    final switchLabel = switch (statusSwitch) {
      EnforcementStatus.notOpened => locale.planSwitchStatusNotOpened,
      _ => null,
    };

    final deadline = step.showsBadge ? null : _deadlineText(context);
    final dueLabel = dueDate == null
        ? null
        : AppDateFormat.dayMonth(dueDate, appLocale);
    final captionLines = <String>[
      if (step.body.isNotEmpty) step.body,
      ?deadline,
    ];

    return StepCard(
      number: step.number,
      title: step.title,
      // Ни тела, ни срока — подписи нет совсем, а не пустая строка с отступом.
      caption: captionLines.isEmpty ? null : captionLines.join('\n'),
      badge: switch ((step.deadlineBadge, dueLabel)) {
        (PlanDeadlineBadge.reply, final date?) => WaitBadge(
          label: locale.planWaitBadge(date),
        ),
        (PlanDeadlineBadge.submit, final date?) => SubmitBadge(
          label: locale.planSubmitBadge(date),
        ),
        // Срок прошёл, в шаге — ходатайство (D83, SPEC AG-0047 §6).
        (PlanDeadlineBadge.overdue, _) => StatusPill(
          label: switch (step.deadline) {
            Deadline(kind: DeadlineKind.workingDays, :final value) =>
              locale.planDeadlineOverdueDays(value),
            _ => locale.planDeadlineOverdue,
          },
          tone: AlgStatusTone.deadEnd,
        ),
        _ => null,
      },
      condition: step.condition,
      choice: step.alternatives.isEmpty
          ? null
          : StepAlternatives(
              orLabel: locale.planAlternativesOr,
              options: <StepAlternativeOption>[
                for (final alternative in step.alternatives)
                  StepAlternativeOption(
                    title: alternative.title,
                    caption: alternative.body.isEmpty ? null : alternative.body,
                    documents: <Widget>[
                      for (final document in alternative.documents)
                        _Document(
                          document: document,
                          download: download,
                          onEvent: onEvent,
                        ),
                    ],
                  ),
              ],
            ),
      instruction: instruction == null
          ? null
          : InfoBanner(icon: AlgIcons.search, text: instruction),
      // Есть ссылка с условием — все ссылки строками (SPEC AG-0047 §7).
      links: <Widget>[
        for (final link in step.links)
          if (linkLabel(locale, link) case final label?)
            if (step.linkRows)
              SiteRow(
                icon: _linkIcon(link),
                title: label,
                condition: _linkCondition(locale, link),
                onTap: () => onOpenLink(link),
              )
            else
              SiteButton(label: label, onTap: () => onOpenLink(link)),
      ],
      checklist: step.checklist.isEmpty
          ? null
          : StepChecklist(
              title: locale.planChecklistTitle,
              items: step.checklist,
            ),
      howTo: howTo == null
          ? null
          : HowToRow(label: howTo.title, onTap: () => onOpenHowTo(howTo)),
      guide: switch ((step.guideId, guide)) {
        (final guideId?, final status?) => _Guide(
          status: status,
          onTap: () => onEvent(PlanGuideTapped(guideId)),
        ),
        _ => null,
      },
      notes: <Widget>[
        for (final note in step.notes) _Note(note: note, onEvent: onEvent),
      ],
      mark: switch (step.ask) {
        final ask? => _mark(context, ask),
        null => null,
      },
      goToLabel: goToBlock == null
          ? null
          : locale.planGoToBlock(goToBlock.title),
      onGoTo: goToBlock == null
          ? null
          : () => onEvent(PlanGoToBlockTapped(goToBlock)),
      documents: <Widget>[
        for (final document in step.documents)
          _Document(document: document, download: download, onEvent: onEvent),
      ],
      actionLabel:
          switchLabel ?? (replyTarget == null ? null : locale.planReplyArrived),
      actionIcon: switchLabel == null ? null : AlgIcons.swapHoriz,
      onAction: switch ((statusSwitch, switchLabel, replyTarget)) {
        (final status?, _?, _) => () => onEvent(PlanStatusSwitchTapped(status)),
        (_, _, final reply?) => () => onEvent(PlanReplyArrivedTapped(reply)),
        _ => null,
      },
    );
  }

  /// Шаг-отметка (SPEC AG-0054 §1): «Отметить» без ответов, «Вы отметили»
  /// и «Изменить отметку» с ответами; в завершённом деле (D70) — ответы
  /// без кнопки, а без ответов слота нет.
  Widget? _mark(BuildContext context, PlanStepAsk ask) {
    final locale = context.locale;
    final appLocale = Localizations.localeOf(context);
    final answers = <StepMarkAnswer>[
      for (final answer in ask.answers)
        StepMarkAnswer(
          question: answer.question,
          answer: switch (answer.date) {
            final date? => locale.planStepMarkDateAnswer(
              answer.dateLabel ?? locale.kitQuestionDate,
              AppDateFormat.date(date, appLocale),
            ),
            null => answer.option,
          },
        ),
    ];
    if (isReadOnly && answers.isEmpty) return null;

    final hasAnswers = answers.isNotEmpty;

    return StepMark(
      answers: answers,
      label: hasAnswers ? locale.planStepMarkChange : locale.planStepMarkAction,
      icon: hasAnswers ? AlgIcons.edit : AlgIcons.factCheck,
      caption: locale.planStepMarkCaption,
      onTap: isReadOnly ? null : () => onEvent(PlanStepAskTapped(ask)),
    );
  }

  /// Иконка ссылки строкой `SiteRow` (SPEC AG-0047 §7).
  static IconData _linkIcon(StepLink link) => switch (link) {
    StepLink.alimonyIndexationCalc ||
    StepLink.penaltyCalc => AlgIcons.calculate,
    StepLink.rosstatSalaries => AlgIcons.tableChart,
    _ => AlgIcons.search,
  };

  /// Условие второй строкой — подпись клиента в скобках (К-18); у прочих
  /// ссылок условия нет.
  static String? _linkCondition(AppLocalizations locale, StepLink link) =>
      switch (link) {
        StepLink.alimonyIndexationCalc =>
          locale.planLinkAlimonyIndexationCalcCondition,
        StepLink.rosstatSalaries => locale.planLinkRosstatSalariesCondition,
        _ => null,
      };

  /// Подпись «Открыть сайт» — название сервиса; `unknown` — кнопки нет.
  static String? linkLabel(AppLocalizations locale, StepLink link) =>
      switch (link) {
        StepLink.fsspOspSearch => locale.planLinkFsspOspSearch,
        StepLink.fsspIpDatabase => locale.planLinkFsspIpDatabase,
        StepLink.rosimRegional => locale.planLinkRosimRegional,
        StepLink.torgiGovLots => locale.planLinkTorgiGovLots,
        StepLink.alimonyIndexationCalc => locale.planLinkAlimonyIndexationCalc,
        StepLink.rosstatSalaries => locale.planLinkRosstatSalaries,
        StepLink.penaltyCalc => locale.planLinkPenaltyCalc,
        StepLink.fsspWantedSearch => locale.planLinkFsspWantedSearch,
        // PDF иска — не «Открыть сайт», а строка `GuideFileRow` (D83).
        StepLink.adminClaimGuide || StepLink.unknown => null,
      };

  /// Срок под телом шага: дата, если посчиталась, иначе относительный.
  String? _deadlineText(BuildContext context) {
    final locale = context.locale;
    final deadline = step.deadline;
    if (deadline == null) return null;

    final dueDate = step.dueDate;
    if (dueDate != null) {
      return locale.planDeadlineDate(
        AppDateFormat.dayMonth(dueDate, Localizations.localeOf(context)),
      );
    }

    final amount = switch (deadline.kind) {
      DeadlineKind.workingDays => locale.planDeadlineWorkingDays(
        deadline.value,
      ),
      DeadlineKind.calendarDays => locale.planDeadlineCalendarDays(
        deadline.value,
      ),
      DeadlineKind.months => locale.planDeadlineMonths(deadline.value),
      DeadlineKind.unknown => null,
    };
    if (amount == null) return null;

    return switch (deadline.from) {
      DeadlineFrom.delivery => locale.planDeadlineFromDelivery(amount),
      DeadlineFrom.refusal => locale.planDeadlineFromRefusal(amount),
      DeadlineFrom.writReceived => locale.planDeadlineFromWritReceived(amount),
      DeadlineFrom.arrestImposed => locale.planDeadlineFromArrestImposed(
        amount,
      ),
      DeadlineFrom.appraisalDone => locale.planDeadlineFromAppraisalDone(
        amount,
      ),
      DeadlineFrom.rulingReceived => locale.planDeadlineFromRulingReceived(
        amount,
      ),
      DeadlineFrom.lastReply || DeadlineFrom.unknown => amount,
    };
  }
}

/// Плашка шага: юрист — заголовок банка или наш, текст и «Обратиться
/// к юристу» — тот же шит, что у S8-stop; госпошлина и прочее — нейтрально.
/// Текст — модели или клиента из банка по коду (D82).
class _Note extends StatelessWidget {
  const _Note({required this.note, required this.onEvent});

  final PlanStepNote note;
  final ValueChanged<PlanEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return switch (note.kind) {
      PlanStepNoteKind.lawyer => StepNote(
        icon: AlgIcons.gavel,
        tone: StepNoteTone.lawyer,
        title: note.title ?? locale.planNoteLawyerTitle,
        text: note.text,
        lawyerLabel: locale.planStopFindLawyer,
        onLawyer: () => onEvent(const PlanFindLawyerTapped()),
      ),
      PlanStepNoteKind.stateFee => StepNote(
        icon: AlgIcons.payments,
        title: note.title,
        text: note.text,
      ),
      // «Срок ещё не истёк» (SPEC AG-0054 §3): заголовок с датой — наш.
      PlanStepNoteKind.notExpiredYet => StepNote(
        icon: AlgIcons.hourglassTop,
        title: switch (note.until) {
          final until? => locale.planNotBeforeTitle(
            AppDateFormat.dayMonth(until, Localizations.localeOf(context)),
          ),
          null => note.title,
        },
        text: note.text,
      ),
      PlanStepNoteKind.other => StepNote(
        icon: AlgIcons.info,
        title: note.title,
        text: note.text,
      ),
    };
  }
}

/// Подпись строки шита блоков: пояснение «не начат», причина «закрыт»
/// (макет AG-0035, П1; SPEC AG-0051 §3).
String? _blockSubtitle(PlanBlockItem block) => switch (block.state) {
  PlanBlockState.closed => block.closedReason,
  PlanBlockState.notStarted => block.hint,
};

/// Кнопка шита спецблоков (AG-0051, SPEC §2): `secondary md50` с `add`
/// во всю ширину. Есть разделы блоков — «Добавить другой спецблок»
/// (клиент), нет — «Добавить спецблок».
class _AddBlockButton extends StatelessWidget {
  const _AddBlockButton({required this.hasSections, required this.onEvent});

  final bool hasSections;
  final ValueChanged<PlanEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return AppButton(
      label: hasSections ? locale.planAddAnotherBlock : locale.planAddBlock,
      onTap: () => onEvent(const PlanAddBlockTapped()),
      variant: ButtonVariant.secondary,
      size: ButtonSize.md50,
      leading: AlgIcons.add,
    );
  }
}

/// Подпись шапки раздела блока (SPEC AG-0044 §2): вид посчитан в домене,
/// здесь только текст и дата.
String _sectionCaption(BuildContext context, PlanBlockSection section) {
  final locale = context.locale;
  final steps = locale.planSectionSteps(section.stepCount);
  final date = section.caption.date;
  final dateLabel = date == null
      ? ''
      : AppDateFormat.dayMonth(date, Localizations.localeOf(context));

  return switch (section.caption.kind) {
    PlanSectionCaptionKind.overdue => locale.planSectionOverdue(dateLabel),
    PlanSectionCaptionKind.submitBy => locale.planSectionSubmitBy(
      steps,
      dateLabel,
    ),
    PlanSectionCaptionKind.replyBy => locale.planSectionReplyBy(
      steps,
      dateLabel,
    ),
    PlanSectionCaptionKind.done => locale.planSectionDone,
    PlanSectionCaptionKind.count => steps,
  };
}

/// Предупреждение блока первым в разделе (D83, SPEC AG-0047 §6): заголовок
/// и текст клиента из банка — `AlertCard` neutral; «Сначала подать жалобы»,
/// если есть шаг с жалобой и экран не только для чтения. Кода нет в банке —
/// текст модели нейтральной справкой без заголовка (`StepNote` neutral, как
/// незнакомый код плашки шага).
class _BlockWarning extends StatelessWidget {
  const _BlockWarning({required this.warning, required this.onEvent});

  final PlanBlockWarning warning;
  final ValueChanged<PlanEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final title = warning.title;
    final step = warning.complaintStep;
    if (title == null) {
      return StepNote(icon: AlgIcons.info, text: warning.text);
    }

    return AlertCard(
      icon: AlgIcons.warning,
      tone: AlertTone.neutral,
      title: title,
      text: warning.text,
      primaryLabel: step == null
          ? null
          : context.locale.planPretrialFirstComplaints,
      onPrimary: step == null
          ? null
          : () => onEvent(PlanFirstComplaintsTapped(step)),
    );
  }
}

/// PDF-инструкция шага (SPEC AG-0047 §4): тексты под этап, размер — после
/// скачивания; до него — «PDF · для вас, в суд не подаётся».
class _Guide extends StatelessWidget {
  const _Guide({required this.status, required this.onTap});

  final PlanGuideStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final file = status.file;
    final size = file == null
        ? null
        : AppFileSize.format(
            file.sizeBytes,
            locale,
            Localizations.localeOf(context),
          );

    return switch ((status.phase, size)) {
      (PlanGuidePhase.downloading, _) => GuideFileRow(
        title: locale.planGuideTitle,
        subtitle: locale.planGuideDownloading,
        state: GuideFileState.downloading,
        onTap: null,
      ),
      (PlanGuidePhase.downloaded, final size?) => GuideFileRow(
        title: locale.planGuideTitleDownloaded,
        subtitle: locale.planGuideDownloaded(size),
        state: GuideFileState.downloaded,
        actionLabel: locale.planGuideOpen,
        onTap: onTap,
      ),
      (PlanGuidePhase.failed, _) => GuideFileRow(
        title: locale.planGuideTitle,
        subtitle: locale.planGuideFailed,
        state: GuideFileState.failed,
        actionLabel: locale.commonRetry,
        onTap: onTap,
      ),
      _ => GuideFileRow(
        title: locale.planGuideTitle,
        subtitle: size == null
            ? locale.planGuideCaptionNoSize
            : locale.planGuideCaption(size),
        state: GuideFileState.idle,
        onTap: onTap,
      ),
    };
  }
}

/// Подсказка о способе подачи над шагом (SPEC AG-0044 §3): ОСП — прежний
/// текст (D73), «Не возбуждено» — 6 рабочих дней, суд — К-3, блок — текст
/// клиента из банка (D89). Вне шага, tone `info`.
class _SubmitHint extends StatelessWidget {
  const _SubmitHint(this.hint);

  final PlanSubmitHint hint;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return switch (hint.kind) {
      PlanSubmitHintKind.osp => InfoBanner(
        icon: AlgIcons.localPostOffice,
        text: locale.planSubmitHint,
      ),
      PlanSubmitHintKind.ospNotOpened => InfoBanner(
        icon: AlgIcons.localPostOffice,
        text: locale.planSubmitHintNotOpened,
      ),
      PlanSubmitHintKind.block => InfoBanner(
        icon: AlgIcons.localPostOffice,
        text: hint.text ?? locale.planSubmitHint,
      ),
      PlanSubmitHintKind.court => InfoBanner(
        icon: AlgIcons.accountBalance,
        text: locale.planSubmitHintCourt,
      ),
    };
  }
}

/// Строка документа по статусу (SPEC AG-0015 §3.1).
class _Document extends StatelessWidget {
  const _Document({
    required this.document,
    required this.download,
    required this.onEvent,
  });

  final PlanDocumentItem document;
  final PlanDownloadTarget? download;
  final ValueChanged<PlanEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final templateId = document.templateId;
    final muted = context.alg.onSurfaceMuted;
    // Ходатайство на прошедший срок — с пояснением под названием (D83).
    final caption = document.isOverdueOnly
        ? context.locale.planOverdueDocumentCaption
        : null;
    void open() => onEvent(PlanDocumentTapped(templateId));

    return switch (document.status) {
      // Идёт любое скачивание — download неактивна; у этой строки — спиннер.
      PlanDocumentStatus.ready => DocRow.ready(
        title: document.title,
        caption: caption,
        onTap: open,
        isDownloading: download == PlanDownloadDocument(templateId),
        onDownload: download == null
            ? () => onEvent(
                PlanDownloadRequested(PlanDownloadDocument(templateId)),
              )
            : null,
      ),
      PlanDocumentStatus.missing => DocRow.missing(
        title: document.title,
        caption: caption,
        statusLabel: context.locale.planDocMissing,
        onTap: open,
      ),
      // Подан — пилюля вместо скачивания; скачать — с S9 (AG-0022).
      PlanDocumentStatus.submitted => DocRow.submitted(
        title: document.title,
        caption: caption,
        statusLabel: context.locale.planDocSubmitted,
        onTap: open,
      ),
      // Шаблона нет — статуса нет, S9 «шаблон готовится» с паспортом (D61).
      PlanDocumentStatus.noTemplate => DocRow(
        icon: AlgIcons.description,
        title: document.title,
        caption: caption,
        iconColor: muted,
        onTap: open,
      ),
      // Прежняя версия — без статуса, нажатия и скачивания (D72).
      PlanDocumentStatus.archived => DocRow(
        icon: AlgIcons.description,
        title: document.title,
        caption: caption,
        iconColor: muted,
      ),
    };
  }
}

/// Липкая панель: S8 — «Ситуация изменилась» и «Скачать все»; S8-wait —
/// одна «Ситуация изменилась» и подпись «Скачивать нечего…». Готовых
/// в комплекте нет — «Скачать все» не показывается (D56). «Ситуация
/// изменилась» — S5 дела (D58, D72).
class _PlanActions extends StatelessWidget {
  const _PlanActions({
    required this.archive,
    required this.isArchived,
    required this.hasDocuments,
    required this.hasReady,
    required this.download,
    required this.archiveName,
    required this.onEvent,
  });

  /// Прежняя версия — одна «К текущему плану» `secondary md50`; нет хода
  /// текущей — панели нет (D72).
  final PlanVersionArchive? archive;

  /// Дело завершено — без «Ситуация изменилась» (Д-111); скачать можно.
  final bool isArchived;
  final bool hasDocuments;
  final bool hasReady;
  final PlanDownloadTarget? download;
  final String archiveName;
  final ValueChanged<PlanEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    void situationChanged() => onEvent(const PlanSituationChangedTapped());
    // Архив собирается — loading; качается строка — кнопка неактивна.
    final current = download;
    final downloadAll = AppButton(
      label: locale.planDownloadAll,
      onTap: () => onEvent(PlanDownloadAllTapped(archiveName: archiveName)),
      variant: ButtonVariant.primaryGlow,
      leading: AlgIcons.download,
      isLoading: current is PlanDownloadAll,
      isEnabled: current is! PlanDownloadDocument,
    );

    if (archive case final version?) {
      return version.currentTurnId == null
          ? const SizedBox.shrink()
          : StickyActionBar(
              action: AppButton(
                label: locale.planArchiveToCurrent,
                onTap: () => onEvent(const PlanToCurrentTapped()),
                variant: ButtonVariant.secondary,
                size: ButtonSize.md50,
              ),
            );
    }

    if (isArchived) {
      return hasDocuments && hasReady
          ? StickyActionBar(action: downloadAll)
          : const SizedBox.shrink();
    }

    if (!hasDocuments || !hasReady) {
      return StickyActionBar(
        action: AppButton(
          label: locale.planSituationChanged,
          onTap: situationChanged,
          variant: ButtonVariant.primaryGlow,
          leading: AlgIcons.edit,
        ),
        caption: hasDocuments ? null : locale.planNothingToDownload,
      );
    }

    return StickyActionBar(
      companion: AppButton(
        label: locale.planSituationChanged,
        onTap: situationChanged,
        variant: ButtonVariant.secondary,
      ),
      action: downloadAll,
    );
  }
}

/// S8-stop: `AlertCard` с двумя выходами, «Почему останавливаемся»
/// и «Что можно сделать сейчас». Липкой панели нет. Тексты — статичные
/// по `reason_code` (⏳ Q38), `message` модели не показываем.
class _StopContent extends StatelessWidget {
  const _StopContent({required this.stop, required this.onEvent});

  final PlanStopped stop;
  final ValueChanged<PlanEvent> onEvent;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final completedAt = stop.completedAt;
    final texts = _StopTexts.of(context, stop.reason);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SafeArea(
          bottom: false,
          child: ScreenHeader(
            title: locale.planStopTitle,
            subtitle: completedAt == null
                ? stop.caseTitle
                : locale.planStopSubtitle(
                    stop.caseTitle,
                    AppDateFormat.dayMonth(
                      completedAt,
                      Localizations.localeOf(context),
                    ),
                  ),
            onLeadingTap: () => onEvent(const PlanBackTapped()),
          ),
        ),
        Expanded(
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: AlgLayout.scrollPadding.copyWith(
                bottom: AlgLayout.screenGap,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  AlertCard(
                    icon: AlgIcons.block,
                    title: locale.planStopAlertTitle,
                    text: texts.reason,
                    primaryLabel: locale.planStopFindLawyer,
                    onPrimary: () => onEvent(const PlanFindLawyerTapped()),
                    // Завершённое дело — без «Изменить ответ» (Д-111).
                    secondaryLabel: stop.archivedAt == null
                        ? locale.planStopEditAnswer
                        : null,
                    onSecondary: stop.archivedAt == null
                        ? () => onEvent(const PlanEditAnswerTapped())
                        : null,
                  ),
                  ExplanationCard(
                    title: locale.planStopWhyTitle,
                    text: texts.why,
                  ),
                  RequirementsCard(
                    title: locale.planStopCanDoTitle,
                    items: <RequirementItem>[
                      for (final item in texts.canDo)
                        RequirementItem(icon: AlgIcons.check, title: item),
                    ],
                  ),
                ].divider(const SizedBox(height: AlgLayout.screenGap)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Тексты S8-stop по причине; незнакомая — как `out_of_scope`.
class _StopTexts {
  const _StopTexts({
    required this.reason,
    required this.why,
    required this.canDo,
  });

  factory _StopTexts.of(BuildContext context, StopReason reason) {
    final locale = context.locale;

    return switch (reason) {
      StopReason.abroad => _StopTexts(
        reason: locale.planStopReasonAbroad,
        why: locale.planStopWhyAbroad,
        canDo: <String>[
          locale.planStopCanDoAbroad1,
          locale.planStopCanDoAbroad2,
        ],
      ),
      StopReason.appealCassation => _StopTexts(
        reason: locale.planStopReasonAppealCassation,
        why: locale.planStopWhyAppealCassation,
        canDo: <String>[locale.planStopCanDoAppealCassation1],
      ),
      StopReason.outOfScope || StopReason.unknown => _StopTexts(
        reason: locale.planStopReasonOutOfScope,
        why: locale.planStopWhyOutOfScope,
        canDo: <String>[
          locale.planStopCanDoOutOfScope1,
          locale.planStopCanDoOutOfScope2,
        ],
      ),
    };
  }

  final String reason;
  final String why;
  final List<String> canDo;
}

/// Строка «Мои подачи» над шагами (SPEC AG-0023 §1): срок вышел — в ошибке;
/// иначе сколько ждут и ближайший срок — ответа или жалобы.
class _SubmissionsEntry extends StatelessWidget {
  const _SubmissionsEntry({required this.entry, required this.onTap});

  final SubmissionsEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SectionLinkCard(
    title: context.locale.submissionsTitle,
    subtitle: _subtitle(context),
    isError: entry.isOverdue,
    onTap: onTap,
  );

  String? _subtitle(BuildContext context) {
    final locale = context.locale;
    if (entry.isOverdue) {
      return locale.planSubmissionsOverdue(entry.overdueCount);
    }

    final waiting = entry.waitingCount;
    final nearest = entry.nearest;
    if (nearest == null) {
      return waiting > 0 ? locale.planSubmissionsWaiting(waiting) : null;
    }

    final date = AppDateFormat.dayMonth(
      nearest.date,
      Localizations.localeOf(context),
    );

    return switch (nearest.kind) {
      SubmissionDueKind.response => locale.planSubmissionsWaitingNearest(
        waiting,
        date,
      ),
      SubmissionDueKind.appeal =>
        waiting > 0
            ? locale.planSubmissionsWaitingAppeal(waiting, date)
            : locale.planSubmissionsAppeal(date),
    };
  }
}

/// Плашка S8 в архиве (SPEC AG-0046 §4, D79): «Это прежний план от {дата}.
/// Сейчас действует обновлённый.» · «Открыть». Текущей нет в журнале —
/// «Это прежний план от {дата}.» без «Открыть».
class _ArchiveBanner extends StatelessWidget {
  const _ArchiveBanner({
    required this.archive,
    required this.date,
    required this.onOpen,
  });

  final PlanVersionArchive archive;
  final String date;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final canOpen = archive.currentTurnId != null;

    return InfoBanner(
      icon: AlgIcons.history,
      text: canOpen
          ? locale.planArchiveBanner(date)
          : locale.planArchiveBannerNoCurrent(date),
      actionLabel: canOpen ? locale.planArchiveOpen : null,
      onAction: canOpen ? onOpen : null,
    );
  }
}
