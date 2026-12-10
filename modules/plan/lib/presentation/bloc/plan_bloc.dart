import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/bloc.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:plan/domain/entities/download_all_outcome.dart';
import 'package:plan/domain/entities/download_bundle.dart';
import 'package:plan/domain/entities/plan_block_answer.dart';
import 'package:plan/domain/entities/plan_block_item.dart';
import 'package:plan/domain/entities/plan_block_section.dart';
import 'package:plan/domain/entities/plan_outcome.dart';
import 'package:plan/domain/entities/plan_reply_target.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/domain/entities/plan_target.dart';
import 'package:plan/domain/usecases/check_guide_use_case.dart';
import 'package:plan/domain/usecases/download_document_use_case.dart';
import 'package:plan/domain/usecases/download_guide_use_case.dart';
import 'package:plan/domain/usecases/download_plan_documents_use_case.dart';
import 'package:plan/domain/usecases/load_plan_use_case.dart';
import 'package:plan/domain/usecases/open_guide_use_case.dart';
import 'package:plan/presentation/bloc/plan_download_target.dart';
import 'package:plan/presentation/bloc/plan_guide_status.dart';
import 'package:reference/reference.dart';

export 'package:plan/presentation/bloc/plan_download_target.dart';
export 'package:plan/presentation/bloc/plan_guide_status.dart';

part 'plan_command.dart';
part 'plan_event.dart';
part 'plan_state.dart';

/// S8 · План (SPEC AG-0015): итог хода в трёх состояниях — план, план
/// без документов, `stop`. Состояние выбирает данные, а не флаг экрана.
///
/// - Загрузка — [LoadPlanUseCase]: пока не пришли ход, дело и каталог —
///   скелет плана. Нет сети или сервер — ошибка с «Повторить», `404` —
///   без повтора, ход не `ready`/`stop` — к делу.
/// - Скачивание (AG-0017, D56): «Скачать все» — архив готовых документов
///   «сейчас» и «потом», неполный комплект — сначала sheet «Готово N из M»;
///   иконка в строке — один документ. Одно скачивание за раз, итог — тост.
///   Экран закрыт — сборка брошена, тоста нет.
/// - Возврат с изменениями («Пришёл ответ», «Мои подачи», S9) — план
///   перечитывается; у подачи документа шага спецблока появился или
///   изменился ответ — ход блока `{block_id, answers: []}` по первому такому
///   блоку в порядке шагов, а не «Обновить план» → S5 (AG-0039, П8). Не
///   перечитался — сравнение на следующем удачном перечитывании: показанный
///   план остаётся прежним.
/// - «Ситуация изменилась», «Это не так» и «Изменить ответ» — S5 поверх S8
///   (прошлого текста нет, D72); «Это не так» передаёт допущение (D58).
/// - «Действий не требуется» (D74) — план `no_action` без шагов: та же
///   [PlanScreenData], своё состояние; «Ситуация изменилась» и «К текущему
///   плану» — как у плана.
/// - Разделы блоков (AG-0044): выбор «раскрыт / свёрнут» — в состоянии,
///   переживает тихую перезагрузку; «Перейти к блоку» в блок в плане
///   сначала раскрывает раздел, затем просит экран прокрутить к нему.
/// - Шит спецблоков (AG-0051, D85): «Добавить (другой) спецблок» — экран
///   показывает шит из не начатых и закрытых блоков, выбранная строка —
///   вопросы блока. Только чтение или строк нет — кнопки нет, нажатие
///   ничего не делает.
/// - Прежняя версия ([PlanVersionTarget], D72) — S8 в архиве: «Назад»
///   возвращает на S10, «К текущему плану» — текущая S8 вместо этой.
/// - PDF-инструкция шага (D83, SPEC AG-0047 §4): план показан — проверка,
///   лежит ли файл («Скачано»); тап — скачать, открыть или повторить.
///   Работает и в режиме только чтения: это справка. События «Подготовлен
///   документ» (D80) нет. «Сначала подать жалобы» — прокрутка к шагу
///   с жалобой, в режиме только чтения кнопки нет.
class PlanBloc extends BaseBloc<PlanEvent, PlanState>
    with UiCommands<PlanCommand> {
  PlanBloc({
    required PlanTarget target,
    required this._loadPlan,
    required this._downloadPlanDocuments,
    required this._downloadDocument,
    required this._checkGuide,
    required this._downloadGuide,
    required this._openGuide,
    required this._logger,
  }) : super(PlanState(target: target)) {
    on<PlanRequested>(_onRequested, transformer: droppable());
    // По очереди, а не droppable: возврат во время перечитывания несёт свои
    // изменения — ответ по шагу блока не должен потеряться (AG-0039).
    on<PlanRefreshRequested>(_onRefreshRequested, transformer: sequential());
    on<PlanBackTapped>(_onBackTapped);
    on<PlanToCurrentTapped>(_onToCurrentTapped);
    on<PlanDocumentTapped>(_onDocumentTapped);
    on<PlanReplyArrivedTapped>(_onReplyArrivedTapped);
    on<PlanStatusSwitchTapped>(_onStatusSwitchTapped);
    on<PlanSituationChangedTapped>(_onSituationChangedTapped);
    on<PlanAssumptionWrongTapped>(_onAssumptionWrongTapped);
    on<PlanEditAnswerTapped>(_onEditAnswerTapped);
    on<PlanFindLawyerTapped>(_onFindLawyerTapped);
    on<PlanDownloadAllTapped>(_onDownloadAllTapped);
    on<PlanDownloadRequested>(_onDownloadRequested, transformer: droppable());
    on<PlanFillMissingTapped>(_onFillMissingTapped);
    on<PlanSubmissionsTapped>(_onSubmissionsTapped);
    on<PlanAddBlockTapped>(_onAddBlockTapped);
    on<PlanBlockTapped>(_onBlockTapped);
    on<PlanGoToBlockTapped>(_onGoToBlockTapped);
    on<PlanStepAskTapped>(_onStepAskTapped);
    on<PlanBlockSectionToggled>(_onSectionToggled);
    on<PlanFirstComplaintsTapped>(_onFirstComplaintsTapped);
    on<PlanGuidesCheckRequested>(_onGuidesCheckRequested);
    // Одно действие с файлом за раз: двойной тап не качает дважды.
    on<PlanGuideTapped>(_onGuideTapped, transformer: droppable());
  }

  final LoadPlanUseCase _loadPlan;
  final DownloadPlanDocumentsUseCase _downloadPlanDocuments;
  final DownloadDocumentUseCase _downloadDocument;
  final CheckGuideUseCase _checkGuide;
  final DownloadGuideUseCase _downloadGuide;
  final OpenGuideUseCase _openGuide;
  final Logger _logger;

  Future<void> _onRequested(
    PlanRequested event,
    Emitter<PlanState> emit,
  ) async {
    emit(state.copyWith(phase: PlanScreenPhase.loading));
    final result = await _loadPlan(state.target);
    if (isClosed) return;

    result.fold(
      onSuccess: (outcome) => switch (outcome) {
        PlanReady(:final data) => _showPlan(data, emit),
        PlanNoAction(:final data) => emit(
          state.copyWith(phase: PlanScreenPhase.noAction, data: data),
        ),
        PlanStopped() => emit(
          state.copyWith(phase: PlanScreenPhase.stop, stop: outcome),
        ),
        PlanNotAvailable() => addUiCommand(const PlanOpenCaseCommand()),
      },
      onFailure: (failure) {
        switch (failure) {
          // Хода, версии или дела нет — повторять нечего, только к делу
          // (как S6).
          case TurnNotFoundFailure() ||
              PlanNotFoundFailure() ||
              CaseNotFoundFailure():
            emit(state.copyWith(phase: PlanScreenPhase.error, canRetry: false));
          // 401 разбирают `AuthInterceptor` и `SessionExpiredHandler`.
          case UnauthorizedFailure() || RequestCancelledFailure():
            break;
          default:
            emit(state.copyWith(phase: PlanScreenPhase.error, canRetry: true));
        }
      },
    );
  }

  Future<void> _onRefreshRequested(
    PlanRefreshRequested event,
    Emitter<PlanState> emit,
  ) async {
    if (state.phase != PlanScreenPhase.plan) return;

    _loadPlan.forget();
    final result = await _loadPlan(state.target);
    if (isClosed) return;

    result.fold(
      onSuccess: (outcome) {
        switch (outcome) {
          case PlanReady(:final data):
            final before = state.data;
            emit(state.copyWith(data: data));
            add(const PlanGuidesCheckRequested());
            _updateBlockOnAnswer(before, data);
          case PlanNoAction() || PlanStopped() || PlanNotAvailable():
            _logger.info('S8: после S9 ход не план — показанный план остаётся');
        }
      },
      onFailure: (failure) => _logger.info(
        'S8: план после S9 не перечитался — ${failure.runtimeType}',
      ),
    );
  }

  void _showPlan(PlanScreenData data, Emitter<PlanState> emit) {
    emit(state.copyWith(phase: PlanScreenPhase.plan, data: data));
    add(const PlanGuidesCheckRequested());
  }

  /// PDF шагов на устройстве — «Скачано»; не лежит — как было. Идёт
  /// скачивание — не трогаем. Не прочиталось — «Скачать», не ошибка.
  Future<void> _onGuidesCheckRequested(
    PlanGuidesCheckRequested event,
    Emitter<PlanState> emit,
  ) async {
    final ids = {
      for (final step in state.data?.allSteps ?? const <PlanStepItem>[])
        ?step.guideId,
    };
    for (final guideId in ids) {
      final result = await _checkGuide(guideId);
      if (isClosed) return;
      // Идёт скачивание (в том числе начатое, пока проверяли) — его итог
      // важнее.
      if (state.guideOf(guideId).phase == PlanGuidePhase.downloading) continue;

      result.fold(
        onSuccess: (file) => emit(
          state.withGuide(
            guideId,
            file == null
                ? PlanGuideStatus.idle
                : PlanGuideStatus(PlanGuidePhase.downloaded, file),
          ),
        ),
        onFailure: (failure) => _logger.info(
          'S8: PDF $guideId не прочитался — ${failure.runtimeType}',
        ),
      );
    }
  }

  Future<void> _onGuideTapped(
    PlanGuideTapped event,
    Emitter<PlanState> emit,
  ) async {
    final guideId = event.guideId;
    final status = state.guideOf(guideId);

    switch ((status.phase, status.file)) {
      case (PlanGuidePhase.downloading, _):
        return;
      case (PlanGuidePhase.downloaded, final file?):
        await _openGuideFile(guideId, file, emit);
      case _:
        await _downloadGuideFile(guideId, emit);
    }
  }

  Future<void> _downloadGuideFile(
    String guideId,
    Emitter<PlanState> emit,
  ) async {
    emit(
      state.withGuide(
        guideId,
        const PlanGuideStatus(PlanGuidePhase.downloading),
      ),
    );
    final result = await _downloadGuide(guideId);
    if (isClosed) return;

    result.fold(
      onSuccess: (file) => emit(
        state.withGuide(
          guideId,
          PlanGuideStatus(PlanGuidePhase.downloaded, file),
        ),
      ),
      onFailure: (failure) {
        _logger.info('S8: PDF $guideId не скачался — ${failure.runtimeType}');
        emit(
          state.withGuide(
            guideId,
            const PlanGuideStatus(PlanGuidePhase.failed),
          ),
        );
      },
    );
  }

  /// Открыть системным просмотром. Файла уже нет (удалила ОС) — снова
  /// «Скачать». Нечем открыть — строка остаётся «Скачано», текста для этого
  /// случая в SPEC нет.
  Future<void> _openGuideFile(
    String guideId,
    GuideFile file,
    Emitter<PlanState> emit,
  ) async {
    final result = await _openGuide(file);
    if (isClosed) return;

    result.fold(
      onSuccess: (opened) {
        switch (opened) {
          case FileOpenResult.opened:
            break;
          case FileOpenResult.notFound:
            emit(state.withGuide(guideId, PlanGuideStatus.idle));
          case FileOpenResult.noApp || FileOpenResult.failed:
            _logger.info('S8: PDF $guideId не открылся — $opened');
        }
      },
      onFailure: (failure) =>
          _logger.info('S8: PDF $guideId не открылся — ${failure.runtimeType}'),
    );
  }

  /// «Сначала подать жалобы» (К-10): к основному шагу с жалобой. Только
  /// чтение — кнопки нет, нажатию неоткуда взяться.
  void _onFirstComplaintsTapped(
    PlanFirstComplaintsTapped event,
    Emitter<PlanState> emit,
  ) {
    if (state.data?.isReadOnly ?? true) return;

    addUiCommand(PlanScrollToStepCommand(event.planNumber));
  }

  /// Ответ по шагу блока появился или изменился (AG-0039, П8) — ход блока.
  /// Ответы в нескольких блоках — по первому; остальные — плашка «план
  /// устарел» (⏳ Q73).
  void _updateBlockOnAnswer(PlanScreenData? before, PlanScreenData after) {
    if (before == null || after.isReadOnly) return;

    final changed = PlanBlockAnswer.firstChanged(
      before.blockAnswers,
      after.blockAnswers,
    );
    if (changed != null) {
      addUiCommand(
        PlanUpdateBlockCommand(
          blockId: changed.blockId,
          replyKey: changed.fingerprint,
        ),
      );
    }
  }

  void _onBackTapped(PlanBackTapped event, Emitter<PlanState> emit) =>
      addUiCommand(
        state.target is PlanVersionTarget
            ? const PlanCloseCommand()
            : const PlanOpenCaseCommand(),
      );

  void _onToCurrentTapped(PlanToCurrentTapped event, Emitter<PlanState> emit) {
    final turnId = state.data?.archive?.currentTurnId;
    if (turnId != null) addUiCommand(PlanOpenCurrentCommand(turnId));
  }

  void _onDocumentTapped(PlanDocumentTapped event, Emitter<PlanState> emit) =>
      _openDocument(event.templateId);

  /// «Пришёл ответ» (D73): подача есть — её правка, ответ пристава пишется
  /// в неё; нет — S9 документа, где его отмечают поданным. Вернулись
  /// с изменениями — план перечитывается, как после S9 (D61).
  void _onReplyArrivedTapped(
    PlanReplyArrivedTapped event,
    Emitter<PlanState> emit,
  ) {
    final target = event.target;

    switch (target.submission) {
      case final submission?:
        addUiCommand(
          PlanOpenSubmissionEditCommand(
            submission: submission,
            item: target.item,
          ),
        );
      case null:
        _openDocument(target.templateId);
    }
  }

  /// «Изменить статус на «Не возбуждено»» (D84): диалог и анкета готового
  /// дела — через вид и роутер. В режиме только чтения кнопки нет, нажатию
  /// неоткуда взяться.
  void _onStatusSwitchTapped(
    PlanStatusSwitchTapped event,
    Emitter<PlanState> emit,
  ) {
    final data = state.data;
    if (data == null || data.isReadOnly) return;

    addUiCommand(
      PlanSwitchStatusCommand(caseTitle: data.caseTitle, status: event.status),
    );
  }

  /// S9 с шагом для подзаголовка и сроком — первым, где документ стоит,
  /// и днём плана (AG-0022). Одна точка для строки документа, тоста
  /// «Открыть» и «Дозаполнить».
  void _openDocument(String templateId) {
    final step = state.data?.allSteps
        .where(
          (step) => step.documents.any((doc) => doc.templateId == templateId),
        )
        .firstOrNull;

    addUiCommand(
      PlanOpenDocumentCommand(
        templateId,
        stepNumber: step?.number,
        stepTitle: step?.title,
        deadline: step?.deadline,
        planCreatedAt: state.data?.createdAt,
      ),
    );
  }

  void _onSituationChangedTapped(
    PlanSituationChangedTapped event,
    Emitter<PlanState> emit,
  ) => _editSituation();

  void _onAssumptionWrongTapped(
    PlanAssumptionWrongTapped event,
    Emitter<PlanState> emit,
  ) => _editSituation(disputedAssumption: event.assumption);

  void _onEditAnswerTapped(
    PlanEditAnswerTapped event,
    Emitter<PlanState> emit,
  ) => _editSituation();

  /// S5 по делу: название — из плана или стопа. Ни того ни другого
  /// (скелет, ошибка) — кнопок нет, нажатию неоткуда взяться.
  void _editSituation({String? disputedAssumption}) {
    final target = switch ((state.data, state.stop)) {
      (final PlanScreenData data, _) => (
        data.caseTitle,
        data.enforcementStatus,
      ),
      (_, final PlanStopped stop) => (stop.caseTitle, stop.enforcementStatus),
      _ => null,
    };
    if (target == null) return;

    final (caseTitle, status) = target;
    addUiCommand(
      PlanEditSituationCommand(
        caseTitle: caseTitle,
        disputedAssumption: disputedAssumption,
        enforcementStatus: status,
      ),
    );
  }

  void _onFindLawyerTapped(
    PlanFindLawyerTapped event,
    Emitter<PlanState> emit,
  ) => addUiCommand(const PlanFindLawyerCommand());

  void _onDownloadAllTapped(
    PlanDownloadAllTapped event,
    Emitter<PlanState> emit,
  ) {
    final bundle = state.bundle;
    if (state.download != null || bundle == null || !bundle.hasReady) return;

    if (bundle.isComplete) {
      add(
        PlanDownloadRequested(PlanDownloadAll(archiveName: event.archiveName)),
      );
    } else {
      addUiCommand(
        PlanShowIncompleteSheetCommand(
          ready: bundle.ready.length,
          missing: bundle.missing,
          archiveName: event.archiveName,
        ),
      );
    }
  }

  void _onSubmissionsTapped(
    PlanSubmissionsTapped event,
    Emitter<PlanState> emit,
  ) {
    final data = state.data;
    if (data == null || data.submissionsEntry == null) return;

    addUiCommand(PlanOpenSubmissionsCommand(data.caseTitle));
  }

  /// Шит спецблоков (D85). Только чтение и пустой шит — кнопки нет,
  /// нажатию неоткуда взяться.
  void _onAddBlockTapped(PlanAddBlockTapped event, Emitter<PlanState> emit) {
    final data = state.data;
    if (data == null || data.isReadOnly || data.blocks.isEmpty) return;

    addUiCommand(PlanShowBlocksCommand(data.blocks));
  }

  void _onBlockTapped(PlanBlockTapped event, Emitter<PlanState> emit) {
    final data = state.data;
    if (data == null || data.isReadOnly) return;

    final block = data.blocks
        .where((item) => item.blockId == event.blockId)
        .firstOrNull;
    if (block == null) return;

    switch (block.state) {
      case PlanBlockState.notStarted:
        addUiCommand(PlanOpenBlockCommand(block.blockId));
      case PlanBlockState.closed:
        addUiCommand(PlanOpenBlockCommand(block.blockId, isRestart: true));
    }
  }

  void _onGoToBlockTapped(PlanGoToBlockTapped event, Emitter<PlanState> emit) {
    if (state.data?.isReadOnly ?? true) return;

    final link = event.link;
    // Блок уже в плане — к его разделу, без нового хода (ревью AG-0037).
    if (link.inPlan) {
      _scrollToSection(link.blockId, emit);
    } else {
      addUiCommand(
        PlanOpenBlockCommand(link.blockId, isRestart: link.isClosed),
      );
    }
  }

  /// Отметка — всегда новый ход блока; в архиве и в завершённом деле
  /// ходов нет (D89).
  void _onStepAskTapped(PlanStepAskTapped event, Emitter<PlanState> emit) {
    if (state.data?.isReadOnly ?? true) return;

    final ask = event.ask;
    addUiCommand(PlanOpenBlockCommand(ask.blockId, ask: ask.questionIds));
  }

  void _onSectionToggled(
    PlanBlockSectionToggled event,
    Emitter<PlanState> emit,
  ) {
    final section = _sectionOf(event.blockId);
    if (section == null) return;

    emit(
      state.copyWith(
        sectionOverrides: {
          ...state.sectionOverrides,
          section.blockId: !state.isSectionExpanded(section),
        },
      ),
    );
  }

  /// Раздел блока раскрыт, остальные не трогаем, — экран прокручивает
  /// к его шапке. Раздела нет (блок вне банка) — ничего.
  void _scrollToSection(String blockId, Emitter<PlanState> emit) {
    final section = _sectionOf(blockId);
    if (section == null) return;

    if (!state.isSectionExpanded(section)) {
      emit(
        state.copyWith(
          sectionOverrides: {...state.sectionOverrides, blockId: true},
        ),
      );
    }
    addUiCommand(PlanScrollToBlockCommand(blockId));
  }

  PlanBlockSection? _sectionOf(String blockId) => state.data?.sections
      .where((section) => section.blockId == blockId)
      .firstOrNull;

  void _onFillMissingTapped(
    PlanFillMissingTapped event,
    Emitter<PlanState> emit,
  ) {
    final first = state.bundle?.missing.firstOrNull;
    if (first != null) _openDocument(first.templateId);
  }

  Future<void> _onDownloadRequested(
    PlanDownloadRequested event,
    Emitter<PlanState> emit,
  ) async {
    if (state.download != null) return;

    emit(state.withDownload(event.target));
    final toast = switch (event.target) {
      final PlanDownloadAll target => await _downloadAll(target),
      PlanDownloadDocument(:final templateId) => await _downloadOne(templateId),
    };
    // Экран закрыт — сборка брошена, тоста нет (D56).
    if (isClosed) return;

    emit(state.withDownload(null));
    if (toast != null) addUiCommand(toast);
  }

  Future<PlanDownloadToastCommand?> _downloadAll(PlanDownloadAll target) async {
    final documents = state.bundle?.ready ?? const <PlanDocumentItem>[];
    if (documents.isEmpty) return null;

    final result = await _downloadPlanDocuments(
      DownloadPlanDocumentsParams(
        caseId: state.target.caseId,
        documents: documents,
        archiveName: target.archiveName,
        entryName: DownloadBundle.entryName,
        isCancelled: () => isClosed,
      ),
    );

    return result.fold(
      onSuccess: (outcome) => switch (outcome) {
        DownloadAllDone(:final count) => PlanDownloadDoneToast(count),
        DownloadAllPartial(
          :final saved,
          :final attempted,
          :final firstFailed,
        ) =>
          PlanDownloadPartialToast(
            saved: saved,
            attempted: attempted,
            failed: firstFailed,
          ),
        DownloadAllFailed() => PlanDownloadFailedToast(
          archiveName: target.archiveName,
        ),
        DownloadAllCancelled() => null,
      },
      // Use case глотает сбои документов; сюда доходит только непредвиденное.
      onFailure: (_) =>
          PlanDownloadFailedToast(archiveName: target.archiveName),
    );
  }

  Future<PlanDownloadToastCommand?> _downloadOne(String templateId) async {
    final result = await _downloadDocument(
      DownloadDocumentParams(
        caseId: state.target.caseId,
        templateId: templateId,
        isCancelled: () => isClosed,
      ),
    );

    return result.fold(
      onSuccess: (outcome) => switch (outcome) {
        DocumentDownloadOutcome.saved => const PlanDocumentDownloadedToast(),
        DocumentDownloadOutcome.missingFields => PlanDocumentMissingFieldsToast(
          templateId,
        ),
        DocumentDownloadOutcome.cancelled => null,
      },
      onFailure: (failure) {
        _logger.info('S8: $templateId не скачался — ${failure.runtimeType}');

        return switch (failure) {
          // 401 рендера разбирает сессия: экран уйдёт на вход.
          UnauthorizedFailure(statusCode: 401) => null,
          _ => PlanDocumentDownloadFailedToast(templateId),
        };
      },
    );
  }
}
