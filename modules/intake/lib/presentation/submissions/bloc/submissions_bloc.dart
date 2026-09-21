import 'package:common_base/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_saver.dart';

part 'submissions_event.dart';
part 'submissions_state.dart';

/// S4.5 — что уже подавалось. В этой задаче только пустое состояние: шаг
/// проходится пустым, прогресс всё равно доходит до 1 (SPEC §3).
///
/// Липкая кнопка сохраняет шаг и ведёт на ситуацию (S5). Указатель анкеты
/// остаётся на S4.5 — повторный вход откроет его.
class SubmissionsBloc extends BaseBloc<SubmissionsEvent, SubmissionsState>
    with UiCommands<IntakeStepCommand> {
  SubmissionsBloc({required this._saver}) : super(const SubmissionsState()) {
    on<SubmissionsEvent>(_onEvent);
  }

  final IntakeStepSaver _saver;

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

    emit(const SubmissionsState());
    addUiCommand(
      isSaved
          ? const IntakeStepSavedCommand()
          : const IntakeDraftNotSavedCommand(),
    );
  }
}
