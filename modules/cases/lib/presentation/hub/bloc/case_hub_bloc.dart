import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/case_hub_data.dart';
import 'package:cases/domain/fact_sections.dart';
import 'package:cases/domain/failures/case_hub_offline_failure.dart';
import 'package:cases/domain/usecases/load_case_hub_use_case.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

part 'case_hub_command.dart';
part 'case_hub_event.dart';
part 'case_hub_state.dart';

/// Хаб дела S3 (D68, «02 Дела»): сводка, текущий план, счётчики
/// документов, факты только для чтения.
///
/// - Загрузка — [LoadCaseHubUseCase]: дело, план, каталог. Нет сети, `5xx`
///   — ошибка с «Повторить» (добирает недостающее); `404` дела — «Дело не
///   найдено» к списку дел.
/// - Возврат на S3 — тихо перечитать всё: план и факты могли смениться.
///   Сеть пропала — остаётся показанное; `404` — показывается всегда.
/// - Идёт разбор (`active_turn_id`) — главное действие «Смотреть разбор»
///   ведёт на S6 этого хода, нового не запускает.
/// - Главное действие: план есть — «Ситуация изменилась», черновик —
///   «Описать ситуацию», устарел — «Обновить план»: всё на S5 с прошлым
///   текстом. `stop` — «Что делать дальше», S8 stop.
/// - «Открыть план» и «Все документы» — S8 по ходу плана (S3.D нет).
///   «Заполнить» — анкета, только у дела из её черновика.
class CaseHubBloc extends BaseBloc<CaseHubEvent, CaseHubState>
    with UiCommands<CaseHubCommand> {
  CaseHubBloc({required String caseId, required this._load})
    : super(CaseHubState(caseId: caseId)) {
    on<CaseHubLoadEvent>(_onLoad, transformer: sequential());
    on<CaseHubEvent>(_onEvent);
  }

  final LoadCaseHubUseCase _load;

  void _onEvent(CaseHubEvent event, Emitter<CaseHubState> emit) {
    final data = state.data;

    switch (event) {
      case CaseHubFactToggled(:final kind):
        final expanded = {...state.expanded};
        if (!expanded.remove(kind)) expanded.add(kind);
        emit(state.copyWith(expanded: expanded));
      case CaseHubFillTapped():
        if (data?.canFillIntake ?? false) {
          addUiCommand(const CaseHubOpenIntakeCommand());
        }
      case CaseHubPlanTapped():
        final turnId = data?.plan?.turnId;
        if (turnId != null) addUiCommand(CaseHubOpenPlanCommand(turnId));
      case CaseHubMainActionTapped():
        if (data == null) return;
        final activeTurnId = data.activeTurnId;
        final stopTurnId = data.stopTurnId;
        addUiCommand(
          activeTurnId != null
              ? CaseHubOpenTurnCommand(activeTurnId)
              : data.kind == CaseHubKind.stop && stopTurnId != null
              ? CaseHubOpenPlanCommand(stopTurnId)
              : CaseHubOpenSituationCommand(
                  caseTitle: data.title,
                  previousText: data.facts.situation?.text,
                ),
        );
      case CaseHubBackTapped():
        addUiCommand(const CaseHubBackCommand());
      case CaseHubToCasesTapped():
        addUiCommand(const CaseHubToCasesCommand());
      case CaseHubLoadEvent():
        // Разбирает [_onLoad].
        break;
    }
  }

  Future<void> _onLoad(
    CaseHubLoadEvent event,
    Emitter<CaseHubState> emit,
  ) async {
    switch (event) {
      case CaseHubRequested():
        emit(state.copyWith(phase: CaseHubPhase.loading));
        await _reload(emit, showErrors: true);
      case CaseHubRefreshed():
        _load.forget();
        await _reload(emit, showErrors: state.phase != CaseHubPhase.ready);
    }
  }

  Future<void> _reload(
    Emitter<CaseHubState> emit, {
    required bool showErrors,
  }) async {
    final result = await _load(state.caseId);
    if (isClosed) return;

    result.fold(
      onSuccess: (data) => emit(
        state.copyWith(
          phase: CaseHubPhase.ready,
          data: data,
          error: const ValueWrapper(null),
          cachedHeader: const ValueWrapper(null),
        ),
      ),
      onFailure: (failure) {
        final error = switch (failure) {
          CaseNotFoundFailure() => CaseHubError.notFound,
          CaseHubOfflineFailure() ||
          NoConnectionFailure() => CaseHubError.offline,
          // 401 разбирают `AuthInterceptor` и `SessionExpiredHandler`.
          UnauthorizedFailure() || RequestCancelledFailure() => null,
          _ => CaseHubError.server,
        };
        final shows =
            error == CaseHubError.notFound || (showErrors && error != null);
        if (!shows) return;

        emit(
          state.copyWith(
            phase: CaseHubPhase.error,
            error: ValueWrapper(error),
            cachedHeader: failure is CaseHubOfflineFailure
                ? ValueWrapper(failure.cached)
                : null,
          ),
        );
      },
    );
  }
}
