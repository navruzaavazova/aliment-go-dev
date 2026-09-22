import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/sync_outcome.dart';
import 'package:intake/domain/usecases/sync_intake_draft_use_case.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_saver.dart';

part 'submissions_event.dart';
part 'submissions_state.dart';

/// S4.5 — что уже подавалось. В этой задаче только пустое состояние: шаг
/// проходится пустым, прогресс всё равно доходит до 1 (SPEC §3).
///
/// Липкая кнопка сохраняет шаг и **дожидается отправки** — единственное место,
/// где анкета ждёт сеть (D50): ситуации (S5) нужен `case_id`. Дело есть —
/// к ситуации, даже если последний снимок не ушёл (дошлют следующие отправки);
/// дела нет и создать не вышло — тост («Нет сети» или «Что-то пошло не так»),
/// человек остаётся на S4.5. Дело удалено — ничего: диалог показывает
/// `IntakeFlowBloc` из исходов отправки.
///
/// Указатель анкеты остаётся на S4.5 — повторный вход откроет его.
class SubmissionsBloc extends BaseBloc<SubmissionsEvent, SubmissionsState>
    with UiCommands<IntakeStepCommand> {
  SubmissionsBloc({required this._saver, required this._syncDraft})
    : super(const SubmissionsState()) {
    on<SubmissionsEvent>(_onEvent);
  }

  final IntakeStepSaver _saver;
  final SyncIntakeDraftUseCase _syncDraft;

  Future<void> _onEvent(
    SubmissionsEvent event,
    Emitter<SubmissionsState> emit,
  ) async {
    switch (event) {
      case SubmissionsSubmittedEvent():
        await _onSubmitted(emit);
    }
  }

  Future<void> _onSubmitted(Emitter<SubmissionsState> emit) async {
    if (state.isSaving) return;

    emit(const SubmissionsState(isSaving: true));
    final isSaved = await _saver.save(IntakeStep.submissions);
    if (isClosed) return;

    if (!isSaved) {
      emit(const SubmissionsState());
      addUiCommand(const IntakeDraftNotSavedCommand());

      return;
    }

    // Сохранение уже запустило отправку; этот вызов дожидается её же
    // и досылает свежий снимок, если он появился за время запроса (D45).
    final result = await _syncDraft(const EmptyUseCaseParams());
    if (isClosed) return;

    emit(const SubmissionsState());
    final command = switch (result.fold(
      onSuccess: (outcome) => outcome,
      // Сервис отправки исключений не бросает — сюда попадает только баг.
      onFailure: onFailure,
    )) {
      SyncSynced(:final caseId, :final caseTitle) ||
      SyncDeferred(
        caseId: final caseId?,
        caseTitle: final caseTitle?,
      ) => IntakeFinishedCommand(caseId: caseId, caseTitle: caseTitle),
      SyncDeferred(:final reason) => IntakeNotSentCommand(
        isNoConnection: reason == SyncDeferReason.noConnection,
      ),
      SyncCaseGone() => null,
    };

    if (command != null) addUiCommand(command);
  }
}
