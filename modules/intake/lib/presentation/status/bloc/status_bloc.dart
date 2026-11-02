import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/failures/intake_failure.dart';
import 'package:intake/domain/services/clock.dart';
import 'package:intake/domain/usecases/save_intake_status_use_case.dart';
import 'package:intake/presentation/debtor/debtor_form.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_state.dart';
import 'package:intake/presentation/status/status_form.dart';

part 'status_event.dart';

typedef StatusState = IntakeStepState<StatusForm, StatusField>;

/// Шаг «Исполнительное производство» — первый шаг анкеты (D73).
///
/// «Дальше»: без выбора — ошибка у поля; статус сменился, а в анкете уже
/// пройдены шаги, которые от него зависят (S4.4, S4.6, подачи), — диалог
/// подтверждения: «Сменить» сотрёт скрытое (D47), «Отмена» — статус
/// и черновик прежние. Первый выбор и тот же статус — без диалога.
///
/// Сохраняет `SaveIntakeStatusUseCase`, а не общий `IntakeStepSaver`:
/// при смене статуса набор пройденных шагов сужается, а обычное
/// сохранение его только объединяет.
class StatusBloc extends BaseBloc<StatusEvent, StatusState>
    with UiCommands<IntakeStepCommand> {
  StatusBloc({
    required this._session,
    required this._saveStatus,
    required this._clock,
  }) : super(
         StatusState(
           form:
               _session.formOf<StatusForm>() ??
               StatusForm.fromDraft(_session.draft),
         ),
       ) {
    on<StatusEvent>(_onEvent);
  }

  final IntakeSession _session;
  final SaveIntakeStatusUseCase _saveStatus;
  final Clock _clock;

  /// Шаги, ответы которых теряются при смене статуса.
  static const Set<IntakeStep> _dependentSteps = <IntakeStep>{
    IntakeStep.enforcement,
    IntakeStep.debtor,
    IntakeStep.submissions,
  };

  Future<void> _onEvent(StatusEvent event, Emitter<StatusState> emit) async {
    switch (event) {
      case StatusSelectedEvent(:final status):
        final form = StatusForm(status: status);
        _session.keep(form);
        emit(state.edited(form, field: StatusField.status));
      case StatusSubmittedEvent():
        await _onSubmitted(emit);
      case StatusChangeAnsweredEvent(:final isConfirmed):
        if (isConfirmed) {
          await _save(emit);
        } else {
          _restoreSaved(emit);
        }
    }
  }

  Future<void> _onSubmitted(Emitter<StatusState> emit) async {
    if (state.isSaving) return;

    final errors = state.form.validate(today: _clock.today());
    if (errors.isNotEmpty) {
      emit(state.copyWith(errors: errors));
      addUiCommand(IntakeScrollToFieldCommand(errors.keys.first));

      return;
    }

    if (_needsConfirm(_session.draft)) {
      addUiCommand(const IntakeConfirmStatusChangeCommand());

      return;
    }

    await _save(emit);
  }

  /// «Отмена» в диалоге: статус не меняется — чип возвращается к статусу
  /// черновика, а введённое забывается и в сессии (ревью AG-0034).
  void _restoreSaved(Emitter<StatusState> emit) {
    final form = StatusForm.fromDraft(_session.draft);
    _session.keep(form);
    emit(StatusState(form: form));
  }

  bool _needsConfirm(IntakeDraft draft) {
    final saved = draft.enforcement.status;
    final isChosen = saved != null && saved != EnforcementStatus.unknown;

    return isChosen &&
        saved != state.form.status &&
        draft.completedSteps.any(_dependentSteps.contains);
  }

  Future<void> _save(Emitter<StatusState> emit) async {
    final status = state.form.status;
    if (status == null || state.isSaving) return;

    emit(state.copyWith(isSaving: true));
    final result = await _saveStatus(
      SaveIntakeStatusParams(draft: _session.draft, status: status),
    );
    if (isClosed) return;

    emit(state.copyWith(isSaving: false));
    result.fold(
      onSuccess: (draft) {
        _session.draft = draft;
        if (!draft.route.contains(IntakeStep.debtor)) {
          _session.forget<DebtorForm>();
        }
        addUiCommand(const IntakeStepSavedCommand());
      },
      onFailure: (AppFailure failure) => switch (failure) {
        IntakeDraftNotSavedFailure() => addUiCommand(
          const IntakeDraftNotSavedCommand(),
        ),
        _ => throw failure,
      },
    );
  }
}
