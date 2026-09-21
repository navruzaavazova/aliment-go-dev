import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/bloc.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/services/clock.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_saver.dart';
import 'package:intake/presentation/shared/intake_step_state.dart';
import 'package:intake/presentation/writ/writ_form.dart';

part 'writ_event.dart';

typedef WritState = IntakeStepState<WritForm, WritField>;

/// S4.3 — исполнительный документ. Цикл тот же, что у остальных шагов;
/// смена вида назначения снимает ошибки размера целиком: поля под ним
/// меняются, и старые ошибки висели бы на скрытых полях.
class WritBloc extends BaseBloc<WritEvent, WritState>
    with UiCommands<IntakeStepCommand> {
  WritBloc({required this._session, required this._saver, required this._clock})
    : super(
        WritState(
          form:
              _session.formOf<WritForm>() ??
              WritForm.fromDraft(_session.draft.writ),
        ),
      ) {
    on<WritEvent>(_onEvent);
  }

  final IntakeSession _session;
  final IntakeStepSaver _saver;
  final Clock _clock;

  /// Ошибки, которые зависят от вида назначения.
  static const Set<WritField> _sizeFields = <WritField>{
    WritField.alimonyKind,
    WritField.share,
    WritField.fixedAmount,
    WritField.fixedSince,
  };

  Future<void> _onEvent(WritEvent event, Emitter<WritState> emit) async {
    final form = state.form;

    switch (event) {
      case WritTypeChangedEvent(:final type):
        _keep(emit, state.copyWith(form: form.withType(type)));
      case WritTextChangedEvent(:final field, :final text):
        _keep(emit, state.edited(form.withText(field, text), field: field));
      case WritKindChangedEvent(:final kind):
        _keep(
          emit,
          state.copyWith(
            form: form.withKind(kind),
            errors: {...state.errors}
              ..removeWhere((field, _) => _sizeFields.contains(field)),
          ),
        );
      case WritShareChangedEvent(:final share):
        _keep(
          emit,
          state.edited(form.withShare(share), field: WritField.share),
        );
      case WritSubmittedEvent():
        await _onSubmitted(emit);
    }
  }

  void _keep(Emitter<WritState> emit, WritState next) {
    _session.keep(next.form);
    emit(next);
  }

  Future<void> _onSubmitted(Emitter<WritState> emit) async {
    if (state.isSaving) return;

    final errors = state.form.validate(today: _clock.today());
    if (errors.isNotEmpty) {
      emit(state.copyWith(errors: errors));
      addUiCommand(IntakeScrollToFieldCommand(errors.keys.first));

      return;
    }

    emit(state.copyWith(isSaving: true));
    final isSaved = await _saver.save(IntakeStep.writ, state.form);
    if (isClosed) return;

    emit(state.copyWith(isSaving: false));
    addUiCommand(
      isSaved
          ? const IntakeStepSavedCommand()
          : const IntakeDraftNotSavedCommand(),
    );
  }
}
