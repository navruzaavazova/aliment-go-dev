import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:cases/domain/case_actions_resolver.dart';
import 'package:cases/domain/entities/case_action.dart';
import 'package:cases/domain/entities/case_actions_menu.dart';
import 'package:cases/domain/entities/case_list_item.dart';
import 'package:cases/domain/entities/case_state.dart';
import 'package:cases/domain/entities/cases_overview.dart';
import 'package:cases/domain/entities/complaint_target.dart';
import 'package:cases/domain/entities/now_item.dart';
import 'package:cases/domain/entities/removal_details.dart';
import 'package:cases/domain/repository_interfaces/cases_prefs_repository.dart';
import 'package:cases/domain/usecases/load_cases_use_case.dart';
import 'package:cases/domain/usecases/resolve_complaint_use_case.dart';
import 'package:cases/domain/usecases/set_case_archived_use_case.dart';
import 'package:cases/domain/usecases/start_new_case_use_case.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

part 'cases_command.dart';
part 'cases_event.dart';
part 'cases_state.dart';

/// Список дел S2 с карточкой «Сейчас» (D68, D69).
///
/// - Загрузка — [LoadCasesUseCase]: скелеты, затем список, пусто или «Нет
///   связи» (нет сети и `5xx` — одно состояние, кэша нет). `401` —
///   общий обработчик сессии.
/// - Тихий перезапрос — возврат на S2 и pull-to-refresh: ошибка не
///   показывается, остаётся показанный список.
/// - Действие «Сейчас» и шита ведёт прямо к поводу: жалоба — S9 (шаг
///   плана добирает [ResolveComplaintUseCase], кнопка в это время —
///   в загрузке), stop, «Дозаполнить», «Скачать» — S8, «Обновить план» — S5.
/// - Карточка дела — S3; «Идёт разбор» — S6 хода; черновик с анкетой
///   на устройстве и анкета без дела — анкета (SPEC §1, Д-98).
/// - «Новое дело» — [StartNewCaseUseCase]: анкета продолжается или
///   начинается чистой; дослать не вышло — тост, анкета не открывается.
/// - Действия с делом (AG-0031): долгое нажатие — шит; удаление —
///   [CaseRemovalQueue]: карточка скрыта, пока висит тост «Отменить»,
///   запрос уходит, когда тост закрылся или блок закрыт (ушли с S2);
///   завершение и возврат — [SetCaseArchivedUseCase], затем тихий перезапрос.
class CasesBloc extends BaseBloc<CasesEvent, CasesState>
    with UiCommands<CasesCommand> {
  CasesBloc({
    required this._load,
    required this._startNew,
    required this._resolveComplaint,
    required this._setArchived,
    required this._removals,
    required this._prefs,
  }) : super(CasesState(isArchivedExpanded: !_prefs.isArchivedCollapsed)) {
    _removalFailures = _removals.failures.listen(
      (removal) => add(CasesRemovalFailed(removal)),
    );
    // Удаление с S3 ставит в очередь S3, а тост «Отменить» — здесь.
    _removalScheduled = _removals.scheduled.listen(
      (removal) => add(CasesRemovalScheduled(removal)),
    );
    on<CasesRequested>(_onRequested, transformer: droppable());
    // Не droppable: у pull-to-refresh свой `done` — потерянное событие
    // оставило бы индикатор крутиться.
    on<CasesRefreshed>(_onRefreshed, transformer: sequential());
    on<CasesNewCaseTapped>(_onNewCase, transformer: droppable());
    on<CasesNowActionTapped>(_onNowAction, transformer: droppable());
    on<CasesArchiveConfirmed>(
      (event, emit) => _setArchivedTo(emit, event.caseId, isArchived: true),
      transformer: droppable(),
    );
    on<CasesRestoreRequested>(
      (event, emit) => _setArchivedTo(emit, event.caseId, isArchived: false),
      transformer: droppable(),
    );
    on<CasesRemovalToastClosed>(_onRemovalToastClosed);
    on<CasesRemovalRetried>(_onRemovalRetried);
    on<CasesEvent>(_onEvent);
  }

  final LoadCasesUseCase _load;
  final StartNewCaseUseCase _startNew;
  final ResolveComplaintUseCase _resolveComplaint;
  final SetCaseArchivedUseCase _setArchived;
  final CaseRemovalQueue _removals;
  final CasesPrefsRepository _prefs;

  late final StreamSubscription<CaseRemoval> _removalFailures;
  late final StreamSubscription<CaseRemoval> _removalScheduled;

  /// Ушли с S2 — то, что ждёт удаления, уходит сейчас: «Отменить» уже
  /// никто не нажмёт (SPEC §3).
  @override
  Future<void> close() async {
    await _removalFailures.cancel();
    await _removalScheduled.cancel();
    unawaited(_removals.flush());

    return super.close();
  }

  void _onEvent(CasesEvent event, Emitter<CasesState> emit) {
    switch (event) {
      case CasesCaseTapped(:final item):
        addUiCommand(_openCard(item));
      case CasesNowCaseTapped(:final item):
        addUiCommand(CasesOpenCaseCommand(item.caseId));
      case CasesMoreTapped():
        final items = state.overview?.now.all ?? const <NowItem>[];
        if (items.length > 1) addUiCommand(CasesShowSheetCommand(items));
      case CasesLoginTapped():
        addUiCommand(const CasesOpenLoginCommand());
      case CasesProfileTapped():
        addUiCommand(const CasesOpenProfileCommand());
      case CasesArchivedTapped(:final caseId):
        addUiCommand(CasesOpenCaseCommand(caseId));
      case CasesArchivedToggled():
        final isExpanded = !state.isArchivedExpanded;
        emit(state.copyWith(isArchivedExpanded: isExpanded));
        unawaited(_prefs.setArchivedCollapsed(isCollapsed: !isExpanded));
      case CasesActionsRequested(:final summary, :final draftStep):
        _showActions(summary, draftStep);
      case CasesActionChosen(:final action, :final summary, :final draftStep):
        _onActionChosen(action, summary, draftStep);
      case CasesDeleteConfirmed(:final removal):
        // Карточку и тост — по событию очереди, как и удаление с S3.
        _removals.schedule(removal);
      case CasesRemovalScheduled(:final removal):
        emit(_withHidden(state));
        addUiCommand(CasesRemovalToastCommand(removal));
      case CasesRemovalUndone(:final removal):
        _removals.undo(removal);
        emit(_withHidden(state));
      case CasesRemovalFailed(:final removal):
        emit(_withHidden(state));
        if (removal is CaseDeletion) {
          addUiCommand(
            CasesActionToastCommand(
              CasesActionToast.deleteFailed,
              retry: CasesRemovalRetried(removal),
            ),
          );
        }
      case CasesRequested() ||
          CasesRefreshed() ||
          CasesNewCaseTapped() ||
          CasesNowActionTapped() ||
          CasesArchiveConfirmed() ||
          CasesRestoreRequested() ||
          CasesRemovalToastClosed() ||
          CasesRemovalRetried():
        // Разбирают свои обработчики.
        break;
    }
  }

  /// Скрытые карточки — из очереди: она одна на процесс и знает, что ещё
  /// ждёт удаления, даже если S2 открыли заново.
  CasesState _withHidden(CasesState from) => from.copyWith(
    hiddenCaseIds: _removals.pendingCaseIds,
    isDraftHidden: _removals.isDraftPending,
  );

  void _showActions(CaseSummary? summary, IntakeProgress? draftStep) {
    final menu = switch ((summary, draftStep)) {
      (final summary?, _) => CaseActionsResolver.forCase(summary),
      (null, final step?) => CaseActionsResolver.forLocalDraft(step: step),
      (null, null) => null,
    };
    if (menu == null) return;

    addUiCommand(
      CasesShowActionsCommand(menu, summary: summary, draftStep: draftStep),
    );
  }

  void _onActionChosen(
    CaseAction action,
    CaseSummary? summary,
    IntakeProgress? draftStep,
  ) {
    switch ((action, summary)) {
      case (CaseAction.rename, final summary?):
        addUiCommand(CasesOpenRenameCommand(summary));
      case (CaseAction.archive, final summary?):
        addUiCommand(CasesConfirmArchiveCommand(summary.id));
      case (CaseAction.restore, final summary?):
        add(CasesRestoreRequested(summary.id));
      case (CaseAction.delete, final summary?):
        addUiCommand(
          CasesConfirmDeleteCommand(
            CaseDeletion(summary.id),
            RemovalDetails.of(summary, draftStep: draftStep),
            summary: summary,
          ),
        );
      case (CaseAction.deleteDraft, null) when draftStep != null:
        addUiCommand(
          CasesConfirmDeleteCommand(
            const DraftDeletion(),
            RemovalDetails.ofLocalDraft(step: draftStep),
          ),
        );
      // Пункт без дела, к которому он относится, — так шит не строится.
      case _:
        break;
    }
  }

  Future<void> _onRemovalToastClosed(
    CasesRemovalToastClosed event,
    Emitter<CasesState> emit,
  ) async {
    // Только своё: у удаления, поставленного следом, ещё висит «Отменить».
    await _removals.flush(only: event.removal);
    if (isClosed) return;

    // Карточка остаётся скрытой, пока список не придёт без неё.
    await _reload(emit, showErrors: false, isUserInitiated: false);
  }

  /// «Повторить» — снова в очередь, с тем же тостом «Отменить».
  Future<void> _onRemovalRetried(
    CasesRemovalRetried event,
    Emitter<CasesState> emit,
  ) async => _removals.schedule(event.removal);

  /// Завершить или вернуть в работу (SPEC §4, Д-109). Успех — тост
  /// и тихий перезапрос: дело переезжает между разделами. Идёт ход
  /// (`409 turn_in_progress`) — тост ошибки и перезапрос: пункт станет
  /// неактивным. Уже в нужном статусе (`409 case_archived`) — перезапрос.
  Future<void> _setArchivedTo(
    Emitter<CasesState> emit,
    String caseId, {
    required bool isArchived,
  }) async {
    final result = await _setArchived(
      SetCaseArchivedParams(caseId: caseId, isArchived: isArchived),
    );
    if (isClosed) return;

    final retry = isArchived
        ? CasesArchiveConfirmed(caseId)
        : CasesRestoreRequested(caseId);
    final toast = result.fold<CasesActionToastCommand?>(
      onSuccess: (_) => CasesActionToastCommand(
        isArchived ? CasesActionToast.archived : CasesActionToast.restored,
      ),
      onFailure: (failure) => switch (failure) {
        CaseArchivedFailure() => null,
        // 401 разбирают `AuthInterceptor` и `SessionExpiredHandler`.
        UnauthorizedFailure() || RequestCancelledFailure() => null,
        TurnInProgressFailure() => const CasesActionToastCommand(
          CasesActionToast.archiveFailed,
        ),
        _ => CasesActionToastCommand(
          isArchived
              ? CasesActionToast.archiveFailed
              : CasesActionToast.restoreFailed,
          retry: retry,
        ),
      },
    );
    if (toast != null) addUiCommand(toast);

    await _reload(emit, showErrors: false, isUserInitiated: false);
  }

  static CasesCommand _openCard(CaseListItem item) {
    final summary = item.summary;
    if (summary == null) return const CasesOpenIntakeCommand();

    final turnId = summary.activeTurnId;
    final state = item.state;

    return switch (state.kind) {
      CaseStateKind.analyzing when turnId != null => CasesOpenTurnCommand(
        caseId: summary.id,
        turnId: turnId,
      ),
      CaseStateKind.draft when state.draftVariant == DraftVariant.step =>
        const CasesOpenIntakeCommand(),
      _ => CasesOpenCaseCommand(summary.id),
    };
  }

  Future<void> _onRequested(
    CasesRequested event,
    Emitter<CasesState> emit,
  ) async {
    emit(state.copyWith(phase: CasesPhase.loading));
    await _reload(emit, showErrors: true);
  }

  Future<void> _onRefreshed(
    CasesRefreshed event,
    Emitter<CasesState> emit,
  ) async {
    // Экран ещё в ошибке или грузится — тихий перезапрос показывает
    // исход как первая загрузка: иначе «Нет связи» не ушла бы сама.
    await _reload(
      emit,
      showErrors: state.phase != CasesPhase.list,
      isUserInitiated: event.isUserInitiated,
    );
    event.done?.complete();
  }

  Future<void> _onNewCase(
    CasesNewCaseTapped event,
    Emitter<CasesState> emit,
  ) async {
    emit(state.copyWith(isStarting: true));
    final result = await _startNew(const EmptyUseCaseParams());
    if (isClosed) return;
    emit(state.copyWith(isStarting: false));

    result.fold(
      onSuccess: (outcome) => switch (outcome) {
        StartNewFresh() ||
        StartNewContinue() => addUiCommand(const CasesOpenIntakeCommand()),
        // Гость с законченной анкетой: дело без входа не создать (D68).
        StartNewLoginRequired() => addUiCommand(const CasesOpenLoginCommand()),
        StartNewFailed(reason: StartNewFailure.noConnection) => addUiCommand(
          const CasesToastCommand(CasesToast.noConnection),
        ),
        StartNewFailed() => addUiCommand(
          const CasesToastCommand(CasesToast.startFailed),
        ),
      },
      onFailure: (_) =>
          addUiCommand(const CasesToastCommand(CasesToast.startFailed)),
    );
  }

  Future<void> _onNowAction(
    CasesNowActionTapped event,
    Emitter<CasesState> emit,
  ) async {
    final item = event.item;
    final caseId = item.caseId;
    final action = item.action;

    switch (item.kind) {
      case CaseStateKind.overdue || CaseStateKind.appeal:
        // Пока дотягивается шаг плана, кнопка повода — в загрузке.
        emit(state.copyWith(openingCaseId: ValueWrapper(caseId)));
        await _openComplaint(caseId, action);
        if (!isClosed) {
          emit(state.copyWith(openingCaseId: const ValueWrapper(null)));
        }
      case CaseStateKind.stop ||
          CaseStateKind.needsFields ||
          CaseStateKind.ready:
        final turnId = action?.turnId;
        addUiCommand(
          turnId == null
              ? CasesOpenCaseCommand(caseId)
              : CasesOpenPlanCommand(caseId: caseId, turnId: turnId),
        );
      case CaseStateKind.planStale:
        addUiCommand(
          CasesOpenSituationCommand(caseId: caseId, caseTitle: item.caseTitle),
        );
      // В «Сейчас» их нет (`NowPicker`) — на всякий случай S3.
      case CaseStateKind.analyzing ||
          CaseStateKind.awaitingReply ||
          CaseStateKind.draft:
        addUiCommand(CasesOpenCaseCommand(caseId));
    }
  }

  /// Жалоба из повода: шаг плана добирает [ResolveComplaintUseCase];
  /// жалобы в поводе нет — S3 дела.
  Future<void> _openComplaint(String caseId, NextAction? action) async {
    final templateId = action?.templateId;
    if (templateId == null) {
      addUiCommand(CasesOpenCaseCommand(caseId));

      return;
    }

    final turnId = action?.turnId;
    final fromCatalog = ComplaintTarget(
      caseId: caseId,
      templateId: templateId,
      turnId: turnId,
    );
    final result = await _resolveComplaint(
      NowComplaint(
        caseId: caseId,
        templateId: templateId,
        inPlan: action?.inPlan ?? false,
        turnId: turnId,
      ),
    );
    if (isClosed) return;

    addUiCommand(
      CasesOpenComplaintCommand(
        result.fold(
          onSuccess: (target) => target,
          onFailure: (_) => fromCatalog,
        ),
      ),
    );
  }

  Future<void> _reload(
    Emitter<CasesState> emit, {
    required bool showErrors,
    bool isUserInitiated = true,
  }) async {
    final result = await _load(const EmptyUseCaseParams());
    if (isClosed) return;

    result.fold(
      onSuccess: (overview) {
        final wasStale = state.overview?.isStale ?? false;
        emit(
          _withHidden(
            state.copyWith(
              phase: overview.isEmpty ? CasesPhase.empty : CasesPhase.list,
              overview: overview,
            ),
          ),
        );
        // Список из кэша (Д-104): тост — на первом показе и когда человек
        // сам просил обновить; возврат на экран его не повторяет.
        final reason = overview.staleReason;
        if (reason != null && (isUserInitiated || !wasStale)) {
          addUiCommand(CasesStaleToastCommand(reason));
        }
      },
      onFailure: (failure) {
        // 401 разбирают `AuthInterceptor` и `SessionExpiredHandler`.
        final isSilent =
            failure is UnauthorizedFailure ||
            failure is RequestCancelledFailure;
        if (isSilent || !showErrors) return;

        emit(
          state.copyWith(
            phase: failure is NoConnectionFailure
                ? CasesPhase.offline
                : CasesPhase.serverError,
          ),
        );
      },
    );
  }
}
