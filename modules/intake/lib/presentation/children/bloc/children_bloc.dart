import 'package:common_base/bloc.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/services/clock.dart';
import 'package:intake/presentation/children/children_field.dart';
import 'package:intake/presentation/children/children_form.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_saver.dart';
import 'package:intake/presentation/shared/intake_step_state.dart';

part 'children_event.dart';

typedef ChildrenState = IntakeStepState<ChildrenForm, ChildrenField>;

/// S4.2 — дети. Цикл тот же, что у S4.1: правка ложится в сессию анкеты,
/// «Дальше» проверяет шаг, едет к первой ошибке или сохраняет.
///
/// Удалённая карточка уносит свои ошибки: висеть им больше не на чем.
class ChildrenBloc extends BaseBloc<ChildrenEvent, ChildrenState>
    with UiCommands<IntakeStepCommand> {
  ChildrenBloc({
    required this._session,
    required this._saver,
    required this._clock,
  }) : super(
         ChildrenState(
           form:
               _session.formOf<ChildrenForm>() ??
               ChildrenForm.fromDraft(
                 _session.draft.children,
                 filledOn: _clock.today(),
               ),
         ),
       ) {
    on<ChildrenEvent>(_onEvent);
  }

  final IntakeSession _session;
  final IntakeStepSaver _saver;
  final Clock _clock;

  Future<void> _onEvent(
    ChildrenEvent event,
    Emitter<ChildrenState> emit,
  ) async {
    final form = state.form;

    switch (event) {
      case ChildrenNameChangedEvent(:final childId, :final text):
        _keep(
          emit,
          state.edited(
            form.withFullName(childId, text),
            field: ChildNameField(childId),
          ),
        );
      case ChildrenBirthDateChangedEvent(:final childId, :final text):
        _keep(
          emit,
          state.edited(
            form.withBirthDate(childId, text),
            field: ChildBirthDateField(childId),
          ),
        );
      case ChildrenAddedEvent():
        _keep(
          emit,
          state.edited(form.added(), field: const ChildrenListField()),
        );
      case ChildrenRemovedEvent(:final childId):
        _keep(
          emit,
          state.copyWith(
            form: form.removed(childId),
            errors: {...state.errors}
              ..removeWhere((field, _) => _belongsTo(field, childId)),
          ),
        );
      case ChildrenSubmittedEvent():
        await _onSubmitted(emit);
    }
  }

  void _keep(Emitter<ChildrenState> emit, ChildrenState next) {
    _session.keep(next.form);
    emit(next);
  }

  static bool _belongsTo(ChildrenField field, int childId) => switch (field) {
    ChildNameField(childId: final id) ||
    ChildBirthDateField(childId: final id) => id == childId,
    ChildrenListField() => false,
  };

  Future<void> _onSubmitted(Emitter<ChildrenState> emit) async {
    if (state.isSaving) return;

    final errors = state.form.validate(today: _clock.today());
    if (errors.isNotEmpty) {
      emit(state.copyWith(errors: errors));
      addUiCommand(IntakeScrollToFieldCommand(errors.keys.first));

      return;
    }

    emit(state.copyWith(isSaving: true));
    final isSaved = await _saver.save(IntakeStep.children, state.form);
    if (isClosed) return;

    emit(state.copyWith(isSaving: false));
    addUiCommand(
      isSaved
          ? const IntakeStepSavedCommand()
          : const IntakeDraftNotSavedCommand(),
    );
  }
}
