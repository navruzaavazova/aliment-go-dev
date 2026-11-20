import 'package:case_data/case_data.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:history/domain/entities/case_history_target.dart';
import 'package:history/domain/entities/history_document_place.dart';
import 'package:history/domain/history_timeline.dart';
import 'package:history/domain/usecases/load_case_history_use_case.dart';
import 'package:history/domain/usecases/load_current_plan_turn_use_case.dart';
import 'package:history/domain/usecases/resolve_history_document_use_case.dart';
import 'package:reference/reference.dart';

part 'case_history_command.dart';
part 'case_history_event.dart';
part 'case_history_state.dart';

/// S10 · Вся история (SPEC AG-0033 §2, D72; вид — SPEC AG-0046, D79).
/// Только чтение.
///
/// - Первая страница — [LoadCaseHistoryUseCase] с каталогом. Нет сети,
///   `5xx` — ошибка с «Повторить», `404` — «Дело не найдено». Кэша нет
///   (followups §26).
/// - Следующая — когда конец ленты на экране; не догрузилась — «Повторить»
///   в конце, показанное остаётся. Повтор события по `id` — одно, с более
///   поздним `at` ([HistoryTimeline.append]).
/// - Версия плана — S8 (текущая) или S8 в архиве; подачи и ответ — «Мои
///   подачи». «Дело создано» — без перехода. Ходов в ленте нет.
/// - Подготовленный документ (AG-0046, D80): один — S9 по месту в текущем
///   плане ([ResolveHistoryDocumentUseCase]), не нашёлся — S9 «из
///   каталога»; набор — текущий S8, плана нет — без реакции.
class CaseHistoryBloc extends BaseBloc<CaseHistoryEvent, CaseHistoryState>
    with UiCommands<CaseHistoryCommand> {
  CaseHistoryBloc({
    required CaseHistoryTarget target,
    required this._load,
    required this._resolveDocument,
    required this._loadCurrentPlanTurn,
  }) : super(CaseHistoryState(target: target)) {
    on<CaseHistoryRequested>(_onRequested, transformer: droppable());
    on<CaseHistoryMoreRequested>(_onMoreRequested, transformer: droppable());
    on<CaseHistoryDocumentTapped>(_onDocumentTapped, transformer: droppable());
    on<CaseHistoryEvent>(_onEvent);
  }

  final LoadCaseHistoryUseCase _load;
  final ResolveHistoryDocumentUseCase _resolveDocument;
  final LoadCurrentPlanTurnUseCase _loadCurrentPlanTurn;

  void _onEvent(CaseHistoryEvent event, Emitter<CaseHistoryState> emit) {
    switch (event) {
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
      case CaseHistoryRequested() ||
          CaseHistoryMoreRequested() ||
          CaseHistoryDocumentTapped():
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

    addUiCommand(
      CaseHistoryOpenPlanVersionCommand(
        version: plan.version,
        currentTurnId: state.currentPlan?.turnId,
      ),
    );
  }

  Future<void> _onDocumentTapped(
    CaseHistoryDocumentTapped event,
    Emitter<CaseHistoryState> emit,
  ) async {
    final prepared = state.items
        .whereType<HistoryDocumentsPrepared>()
        .where((item) => item.id == event.eventId)
        .firstOrNull;
    if (prepared == null) return;

    final caseId = state.target.caseId;
    final currentTurnId = state.currentPlan?.turnId;

    if (prepared.templateIds.length == 1) {
      final templateId = prepared.templateIds.single;
      final result = await _resolveDocument(
        ResolveHistoryDocumentParams(
          caseId: caseId,
          templateId: templateId,
          currentTurnId: currentTurnId,
        ),
      );
      if (isClosed) return;

      // Сбои плана use case сам сводит к «из каталога».
      result.fold(
        onSuccess: (place) => addUiCommand(
          CaseHistoryOpenDocumentCommand(templateId: templateId, place: place),
        ),
        onFailure: (_) => addUiCommand(
          CaseHistoryOpenDocumentCommand(
            templateId: templateId,
            place: HistoryDocumentFromCatalog(turnId: currentTurnId),
          ),
        ),
      );

      return;
    }

    if (currentTurnId != null) {
      addUiCommand(CaseHistoryOpenCurrentPlanCommand(currentTurnId));

      return;
    }

    final turn = await _loadCurrentPlanTurn(caseId);
    if (isClosed) return;

    // Плана нет или не загрузился — без реакции (D80).
    final turnId = turn.fold<String?>(
      onSuccess: (turnId) => turnId,
      onFailure: (_) => null,
    );
    if (turnId != null) addUiCommand(CaseHistoryOpenCurrentPlanCommand(turnId));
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
          catalog: chunk.catalog,
          nextCursor: chunk.page.nextCursor,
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
          items: HistoryTimeline.append(state.items, chunk.page.items),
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
