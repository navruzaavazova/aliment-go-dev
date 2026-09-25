import 'package:case_data/case_data.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:plan/domain/entities/plan_outcome.dart';
import 'package:plan/domain/entities/plan_screen_data.dart';
import 'package:plan/domain/entities/plan_target.dart';
import 'package:plan/domain/usecases/load_plan_use_case.dart';

part 'plan_command.dart';
part 'plan_event.dart';
part 'plan_state.dart';

/// S8 · План (SPEC AG-0015): итог хода в трёх состояниях — план, план
/// без документов, `stop`. Состояние выбирает данные, а не флаг экрана.
///
/// - Загрузка — [LoadPlanUseCase]: пока не пришли ход, дело и каталог —
///   скелет плана. Нет сети или сервер — ошибка с «Повторить», `404` —
///   без повтора, ход не `ready`/`stop` — к делу.
/// - Кнопки, поведение которых в других задачах (AG-0016, AG-0017), —
///   заглушки: нажатие пишется в лог и больше ничего не делает.
class PlanBloc extends BaseBloc<PlanEvent, PlanState>
    with UiCommands<PlanCommand> {
  PlanBloc({
    required PlanTarget target,
    required this._loadPlan,
    required this._logger,
  }) : super(PlanState(target: target)) {
    on<PlanRequested>(_onRequested, transformer: droppable());
    on<PlanBackTapped>(_onBackTapped);
    on<PlanDocumentTapped>(_onDocumentTapped);
    on<PlanEditAnswerTapped>(_onEditAnswerTapped);
    on<PlanFindLawyerTapped>(_onFindLawyerTapped);
    on<PlanStubTapped>(_onStubTapped);
  }

  final LoadPlanUseCase _loadPlan;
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
        PlanReady(:final data) => emit(
          state.copyWith(phase: PlanScreenPhase.plan, data: data),
        ),
        PlanStopped() => emit(
          state.copyWith(phase: PlanScreenPhase.stop, stop: outcome),
        ),
        PlanNotAvailable() => addUiCommand(const PlanOpenCaseCommand()),
      },
      onFailure: (failure) {
        switch (failure) {
          // Хода или дела нет — повторять нечего, только к делу (как S6).
          case TurnNotFoundFailure() || CaseNotFoundFailure():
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

  void _onBackTapped(PlanBackTapped event, Emitter<PlanState> emit) =>
      addUiCommand(const PlanOpenCaseCommand());

  void _onDocumentTapped(PlanDocumentTapped event, Emitter<PlanState> emit) =>
      addUiCommand(PlanOpenDocumentCommand(event.templateId));

  void _onEditAnswerTapped(
    PlanEditAnswerTapped event,
    Emitter<PlanState> emit,
  ) {
    final stop = state.stop;
    if (stop == null) return;

    addUiCommand(
      PlanEditSituationCommand(
        caseTitle: stop.caseTitle,
        previousText: stop.situationText,
      ),
    );
  }

  void _onFindLawyerTapped(
    PlanFindLawyerTapped event,
    Emitter<PlanState> emit,
  ) => addUiCommand(const PlanFindLawyerCommand());

  void _onStubTapped(PlanStubTapped event, Emitter<PlanState> emit) => _logger
      .info('S8: «${event.action.name}» — заглушка, ${event.action.task}');
}
