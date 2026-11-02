import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/bloc.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/services/clock.dart';
import 'package:intake/presentation/enforcement/enforcement_form.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_saver.dart';
import 'package:intake/presentation/shared/intake_step_state.dart';

part 'enforcement_event.dart';

typedef EnforcementState = IntakeStepState<EnforcementForm, EnforcementField>;

/// S4.4 — производство и долг, при «не возбуждено» — «Подача листа». Цикл
/// тот же, что у остальных шагов. Статус — с шага 1: форма, введённая
/// раньше, приводится к нему при открытии шага (D73). Смена ответа
/// о постановлении снимает ошибку даты постановления, «По сегодня» — ошибку
/// поля «По», «направляли ли лист» — ошибку даты получения.
class EnforcementBloc extends BaseBloc<EnforcementEvent, EnforcementState>
    with UiCommands<IntakeStepCommand> {
  EnforcementBloc({
    required this._session,
    required this._saver,
    required this._clock,
  }) : super(
         EnforcementState(
           form:
               (_session.formOf<EnforcementForm>() ??
                       EnforcementForm.fromDraft(_session.draft.enforcement))
                   .withStatus(
                     EnforcementForm.statusOf(_session.draft.enforcement),
                   ),
         ),
       ) {
    on<EnforcementEvent>(_onEvent);
  }

  final IntakeSession _session;
  final IntakeStepSaver _saver;
  final Clock _clock;

  Future<void> _onEvent(
    EnforcementEvent event,
    Emitter<EnforcementState> emit,
  ) async {
    final form = state.form;

    switch (event) {
      case EnforcementTextChangedEvent(:final field, :final text):
        _keep(emit, state.edited(form.withText(field, text), field: field));
      case EnforcementOspHeadUnknownChangedEvent(:final isUnknown):
        _keep(
          emit,
          state.edited(
            form.withOspHeadUnknown(isUnknown: isUnknown),
            field: EnforcementField.ospHeadName,
          ),
        );
      case EnforcementDebtApproximateChangedEvent(:final isApproximate):
        _keep(
          emit,
          state.copyWith(
            form: form.withDebtApproximate(isApproximate: isApproximate),
          ),
        );
      case EnforcementCalcOrderChangedEvent(:final answer):
        _keep(
          emit,
          state.edited(
            form.withCalcOrder(answer),
            field: EnforcementField.calcDate,
          ),
        );
      case EnforcementFsspCheckedChangedEvent(:final answer):
        _keep(emit, state.copyWith(form: form.withFsspChecked(answer)));
      case EnforcementRegionChangedEvent(:final code):
        _keep(
          emit,
          state.edited(form.withRegion(code), field: EnforcementField.region),
        );
      case EnforcementPeriodToTodayChangedEvent(:final isToToday):
        _keep(
          emit,
          state.edited(
            form.withPeriodToToday(isToToday: isToToday),
            field: EnforcementField.debtPeriodTo,
          ),
        );
      case EnforcementCalcRequestedChangedEvent(:final answer):
        _keep(emit, state.copyWith(form: form.withCalcRequested(answer)));
      case EnforcementWritSentChangedEvent(:final isSent):
        _keep(
          emit,
          state.edited(
            form.withWritSent(isSent: isSent),
            field: EnforcementField.writReceivedAt,
          ),
        );
      case EnforcementWritChannelChangedEvent(:final channel):
        _keep(emit, state.copyWith(form: form.withWritChannel(channel)));
      case EnforcementClosedReasonChangedEvent(:final reason):
        _keep(emit, state.copyWith(form: form.withClosedReason(reason)));
      case EnforcementWritLostChangedEvent(:final answer):
        _keep(emit, state.copyWith(form: form.withWritLost(answer)));
      case EnforcementClosingOrderChangedEvent(:final answer):
        _keep(emit, state.copyWith(form: form.withClosingOrder(answer)));
      case EnforcementSubmittedEvent():
        await _onSubmitted(emit);
    }
  }

  void _keep(Emitter<EnforcementState> emit, EnforcementState next) {
    _session.keep(next.form);
    emit(next);
  }

  Future<void> _onSubmitted(Emitter<EnforcementState> emit) async {
    if (state.isSaving) return;

    final errors = state.form.validate(today: _clock.today());
    if (errors.isNotEmpty) {
      emit(state.copyWith(errors: errors));
      addUiCommand(IntakeScrollToFieldCommand(errors.keys.first));

      return;
    }

    emit(state.copyWith(isSaving: true));
    final isSaved = await _saver.save(IntakeStep.enforcement, state.form);
    if (isClosed) return;

    emit(state.copyWith(isSaving: false));
    addUiCommand(
      isSaved
          ? const IntakeStepSavedCommand()
          : const IntakeDraftNotSavedCommand(),
    );
  }
}
