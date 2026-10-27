import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/case_list_item.dart';
import 'package:cases/domain/entities/case_state.dart';
import 'package:cases/domain/entities/cases_overview.dart';
import 'package:cases/domain/entities/complaint_target.dart';
import 'package:cases/domain/entities/now_item.dart';
import 'package:cases/domain/usecases/load_cases_use_case.dart';
import 'package:cases/domain/usecases/resolve_complaint_use_case.dart';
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
class CasesBloc extends BaseBloc<CasesEvent, CasesState>
    with UiCommands<CasesCommand> {
  CasesBloc({
    required this._load,
    required this._startNew,
    required this._resolveComplaint,
  }) : super(const CasesState()) {
    on<CasesRequested>(_onRequested, transformer: droppable());
    // Не droppable: у pull-to-refresh свой `done` — потерянное событие
    // оставило бы индикатор крутиться.
    on<CasesRefreshed>(_onRefreshed, transformer: sequential());
    on<CasesNewCaseTapped>(_onNewCase, transformer: droppable());
    on<CasesNowActionTapped>(_onNowAction, transformer: droppable());
    on<CasesEvent>(_onEvent);
  }

  final LoadCasesUseCase _load;
  final StartNewCaseUseCase _startNew;
  final ResolveComplaintUseCase _resolveComplaint;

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
      case CasesRequested() ||
          CasesRefreshed() ||
          CasesNewCaseTapped() ||
          CasesNowActionTapped():
        // Разбирают свои обработчики.
        break;
    }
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
          state.copyWith(
            phase: overview.isEmpty ? CasesPhase.empty : CasesPhase.list,
            overview: overview,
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
