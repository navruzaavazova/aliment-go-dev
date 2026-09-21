import 'package:common_base/bloc.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/services/clock.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:intake/presentation/parties/parties_form.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_saver.dart';
import 'package:intake/presentation/shared/intake_step_state.dart';

part 'parties_event.dart';

typedef PartiesState = IntakeStepState<PartiesForm, PartiesField>;

/// S4.1 — стороны. Проверка по «Дальше», а не по потере фокуса (SPEC §4):
/// ошибки встают разом, экран едет к первой, правка поля снимает его ошибку.
///
/// Каждая правка ложится в сессию анкеты: «назад» снимает экран, а введённое
/// вернётся, когда шаг откроют снова. В хранилище и на сервер уходит только
/// то, что прошло «Дальше».
class PartiesBloc extends BaseBloc<PartiesEvent, PartiesState>
    with UiCommands<IntakeStepCommand> {
  PartiesBloc({
    required this._session,
    required this._saver,
    required this._clock,
  }) : super(
         PartiesState(
           form:
               _session.formOf<PartiesForm>() ??
               PartiesForm.fromDraft(_session.draft.parties),
         ),
       ) {
    on<PartiesEvent>(_onEvent);
  }

  final IntakeSession _session;
  final IntakeStepSaver _saver;
  final Clock _clock;

  Future<void> _onEvent(PartiesEvent event, Emitter<PartiesState> emit) async {
    switch (event) {
      case PartiesTextChangedEvent(:final field, :final text):
        _edit(emit, state.form.withText(field, text), field);
      case PartiesUnknownChangedEvent(:final field, :final isUnknown):
        _edit(emit, state.form.withUnknown(field, isUnknown: isUnknown), field);
      case PartiesSubmittedEvent():
        await _onSubmitted(emit);
    }
  }

  void _edit(Emitter<PartiesState> emit, PartiesForm form, PartiesField field) {
    _session.keep(form);
    emit(state.edited(form, field: field));
  }

  Future<void> _onSubmitted(Emitter<PartiesState> emit) async {
    if (state.isSaving) return;

    final errors = state.form.validate(today: _clock.today());
    if (errors.isNotEmpty) {
      emit(state.copyWith(errors: errors));
      addUiCommand(IntakeScrollToFieldCommand(errors.keys.first));

      return;
    }

    emit(state.copyWith(isSaving: true));
    final isSaved = await _saver.save(IntakeStep.parties, state.form);
    if (isClosed) return;

    emit(state.copyWith(isSaving: false));
    addUiCommand(
      isSaved
          ? const IntakeStepSavedCommand()
          : const IntakeDraftNotSavedCommand(),
    );
  }
}
