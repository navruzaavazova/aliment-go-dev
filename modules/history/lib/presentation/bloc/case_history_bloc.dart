import 'package:case_data/case_data.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:history/domain/entities/case_history_target.dart';
import 'package:history/domain/history_timeline.dart';
import 'package:history/domain/usecases/load_case_history_use_case.dart';
import 'package:reference/reference.dart';

part 'case_history_command.dart';
part 'case_history_event.dart';
part 'case_history_state.dart';

/// S10 · Вся история (SPEC AG-0033 §2, D72). Только чтение.
///
/// - Первая страница — [LoadCaseHistoryUseCase] с банком вопросов
///   и каталогом. Нет сети, `5xx` — ошибка с «Повторить», `404` — «Дело
///   не найдено». Кэша нет (followups §26).
/// - Следующая — когда конец ленты на экране; не догрузилась — «Повторить»
///   в конце, показанное остаётся.
/// - Ход раскрывается на месте; версия плана — S8 (текущая) или S8 в архиве
///   с номером текущей; подача и ответ — «Мои подачи». «Дело создано» —
///   без перехода.
class CaseHistoryBloc extends BaseBloc<CaseHistoryEvent, CaseHistoryState>
    with UiCommands<CaseHistoryCommand> {
  CaseHistoryBloc({required CaseHistoryTarget target, required this._load})
    : super(CaseHistoryState(target: target)) {
    on<CaseHistoryRequested>(_onRequested, transformer: droppable());
    on<CaseHistoryMoreRequested>(_onMoreRequested, transformer: droppable());
    on<CaseHistoryEvent>(_onEvent);
  }

  final LoadCaseHistoryUseCase _load;

  void _onEvent(CaseHistoryEvent event, Emitter<CaseHistoryState> emit) {
    switch (event) {
      case CaseHistoryTurnToggled(:final eventId):
        final expanded = {...state.expanded};
        if (!expanded.remove(eventId)) expanded.add(eventId);
        emit(state.copyWith(expanded: expanded));
      case CaseHistoryPlanTapped(:final eventId):
        _openPlan(eventId);
      case CaseHistorySubmissionsTapped():
        addUiCommand(
          CaseHistoryOpenSubmissionsCommand(
            state.target.caseTitle,
            turnId: state.currentPlan?.turnId,
          ),
        );
      case CaseHistoryBackTapped():
        addUiCommand(const CaseHistoryBackCommand());
      case CaseHistoryToCasesTapped():
        addUiCommand(const CaseHistoryToCasesCommand());
      case CaseHistoryRequested() || CaseHistoryMoreRequested():
        // Разбирают свои обработчики.
        break;
    }
  }

  void _openPlan(String eventId) {
    final plan = state.items
        .whereType<HistoryPlanVersion>()
        .where((item) => item.id == eventId)
        .firstOrNull;
    if (plan == null) return;

    if (plan.isCurrent) {
      addUiCommand(CaseHistoryOpenCurrentPlanCommand(plan.turnId));

      return;
    }

    final current = state.currentPlan;
    addUiCommand(
      CaseHistoryOpenPlanVersionCommand(
        version: plan.version,
        currentVersion: current?.version,
        currentTurnId: current?.turnId,
      ),
    );
  }

  Future<void> _onRequested(
    CaseHistoryRequested event,
    Emitter<CaseHistoryState> emit,
  ) async {
    emit(state.copyWith(phase: CaseHistoryPhase.loading));
    final result = await _load(
      LoadCaseHistoryParams(caseId: state.target.caseId),
    );
    if (isClosed) return;

    result.fold(
      onSuccess: (chunk) => emit(
        CaseHistoryState(
          target: state.target,
          phase: CaseHistoryPhase.list,
          items: chunk.page.items,
          bank: chunk.bank,
          catalog: chunk.catalog,
          nextCursor: chunk.page.nextCursor,
          expanded: state.expanded,
        ),
      ),
      onFailure: (failure) {
        final error = _errorOf(failure);
        if (error == null) return;

        emit(state.copyWith(phase: CaseHistoryPhase.error, error: error));
      },
    );
  }

  Future<void> _onMoreRequested(
    CaseHistoryMoreRequested event,
    Emitter<CaseHistoryState> emit,
  ) async {
    final cursor = state.nextCursor;
    if (state.phase != CaseHistoryPhase.list ||
        cursor == null ||
        state.more == CaseHistoryMore.loading) {
      return;
    }

    emit(state.copyWith(more: CaseHistoryMore.loading));
    final result = await _load(
      LoadCaseHistoryParams(caseId: state.target.caseId, cursor: cursor),
    );
    if (isClosed) return;

    result.fold(
      onSuccess: (chunk) => emit(
        state.copyWith(
          items: List.unmodifiable([...state.items, ...chunk.page.items]),
          catalog: chunk.catalog,
          nextCursor: () => chunk.page.nextCursor,
          more: CaseHistoryMore.idle,
        ),
      ),
      onFailure: (failure) {
        // Дело удалили, пока листали, — показывать нечего.
        if (_errorOf(failure) == CaseHistoryError.notFound) {
          emit(
            state.copyWith(
              phase: CaseHistoryPhase.error,
              error: CaseHistoryError.notFound,
            ),
          );

          return;
        }
        emit(state.copyWith(more: CaseHistoryMore.failed));
      },
    );
  }

  /// `null` — 401 и отмена: их разбирают `AuthInterceptor`
  /// и `SessionExpiredHandler`.
  static CaseHistoryError? _errorOf(AppFailure failure) => switch (failure) {
    CaseNotFoundFailure() => CaseHistoryError.notFound,
    NoConnectionFailure() => CaseHistoryError.offline,
    UnauthorizedFailure() || RequestCancelledFailure() => null,
    _ => CaseHistoryError.server,
  };
}
