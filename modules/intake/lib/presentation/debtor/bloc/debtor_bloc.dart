import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/bloc.dart';
import 'package:intake/domain/entities/debtor_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/services/clock.dart';
import 'package:intake/presentation/debtor/debtor_form.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_saver.dart';
import 'package:intake/presentation/shared/intake_step_state.dart';

part 'debtor_event.dart';

typedef DebtorState = IntakeStepState<DebtorForm, DebtorField>;

/// S4.6 — «О должнике». Цикл тот же, что у остальных шагов: правка →
/// сессия → «Дальше» → ошибки или сохранение. Ответ, закрывший ветку
/// 5.35.1 КоАП, снимает и ошибку её даты.
class DebtorBloc extends BaseBloc<DebtorEvent, DebtorState>
    with UiCommands<IntakeStepCommand> {
  DebtorBloc({
    required this._session,
    required this._saver,
    required this._clock,
  }) : super(
         DebtorState(
           form:
               _session.formOf<DebtorForm>() ??
               DebtorForm.fromDraft(_session.draft.debtor),
         ),
       ) {
    on<DebtorEvent>(_onEvent);
  }

  final IntakeSession _session;
  final IntakeStepSaver _saver;
  final Clock _clock;

  Future<void> _onEvent(DebtorEvent event, Emitter<DebtorState> emit) async {
    final form = state.form;

    switch (event) {
      case DebtorAnswerEvent():
        final next = form.withAnswers(_answered(form.answers, event));
        _keep(
          emit,
          next.answers.showsAdministrativeDetails
              ? state.copyWith(form: next)
              : state.edited(next, field: DebtorField.administrativeDate),
        );
      case DebtorAdministrativeDateChangedEvent(:final text):
        _keep(
          emit,
          state.edited(
            form.withAdministrativeDate(text),
            field: DebtorField.administrativeDate,
          ),
        );
      case DebtorSubmittedEvent():
        await _onSubmitted(emit);
    }
  }

  /// Ответы после события; что при этом скрывается, решает черновик (D47).
  static DebtorDraft _answered(
    DebtorDraft answers,
    DebtorAnswerEvent event,
  ) => switch (event) {
    DebtorWantedChangedEvent(:final answer) => answers.withWanted(answer),
    DebtorHidingSignsChangedEvent(:final answer) => answers.withHidingSigns(
      answer,
    ),
    DebtorEmploymentChangedEvent(:final answer) => answers.withEmployment(
      answer,
    ),
    DebtorPropertyChangedEvent(:final answer) => answers.withHasProperty(
      answer,
    ),
    DebtorMarriageChangedEvent(:final answer) => answers.withNewMarriage(
      answer,
    ),
    DebtorSpousePropertyChangedEvent(:final answer) =>
      answers.withSpouseProperty(answer),
    DebtorSpouseKindToggledEvent(:final kind) =>
      answers.toggleSpousePropertyKind(kind),
    DebtorDrivesCarChangedEvent(:final answer) => answers.withDrivesCar(answer),
    DebtorAdministrativeChangedEvent(:final answer) =>
      answers.withAdministrative(answer),
    DebtorWorksServedChangedEvent(:final answer) => answers.withWorksServed(
      answer,
    ),
    DebtorCriminalChangedEvent(:final answer) => answers.withCriminal(answer),
    DebtorDocumentToggledEvent(:final document) => answers.toggleDocument(
      document,
    ),
    DebtorNoDocumentsChangedEvent(:final isNone) => answers.withNoDocuments(
      isNone: isNone,
    ),
  };

  void _keep(Emitter<DebtorState> emit, DebtorState next) {
    _session.keep(next.form);
    emit(next);
  }

  Future<void> _onSubmitted(Emitter<DebtorState> emit) async {
    if (state.isSaving) return;

    final errors = state.form.validate(today: _clock.today());
    if (errors.isNotEmpty) {
      emit(state.copyWith(errors: errors));
      addUiCommand(IntakeScrollToFieldCommand(errors.keys.first));

      return;
    }

    emit(state.copyWith(isSaving: true));
    final isSaved = await _saver.save(IntakeStep.debtor, state.form);
    if (isClosed) return;

    emit(state.copyWith(isSaving: false));
    addUiCommand(
      isSaved
          ? const IntakeStepSavedCommand()
          : const IntakeDraftNotSavedCommand(),
    );
  }
}
