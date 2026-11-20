import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/intake_target.dart';
import 'package:intake/domain/failures/intake_failure.dart';
import 'package:intake/domain/services/clock.dart';
import 'package:intake/domain/usecases/save_intake_status_use_case.dart';
import 'package:intake/presentation/debtor/debtor_form.dart';
import 'package:intake/presentation/enforcement/enforcement_form.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:intake/presentation/parties/parties_form.dart';
import 'package:intake/presentation/shared/intake_step_command.dart';
import 'package:intake/presentation/shared/intake_step_state.dart';
import 'package:intake/presentation/status/status_form.dart';
import 'package:intake/presentation/writ/writ_form.dart';

part 'status_event.dart';

typedef StatusState = IntakeStepState<StatusForm, StatusField>;

/// Шаг «Исполнительное производство» — первый шаг анкеты (D73); при
/// «не возбуждено» — с вопросом о листе раскрытием (D84).
///
/// «Дальше»: без выбора — ошибка у поля, без ответа о листе — ошибка
/// у раскрытия; статус сменился, а в анкете уже пройдены шаги, которые
/// от него зависят (S4.4, S4.6, подачи), — диалог «Сменить статус
/// производства?»; тот же статус «не возбуждено», но сменился ответ о листе,
/// а после шага 1 что-то пройдено, — диалог «Сменить ответ?». «Сменить»
/// сотрёт скрытое (D47), «Отмена» — статус, ответ и черновик прежние.
/// Первый выбор и то же самое — без диалога.
///
/// Сохраняет `SaveIntakeStatusUseCase`, а не общий `IntakeStepSaver`:
/// при смене статуса набор пройденных шагов сужается, а обычное
/// сохранение его только объединяет.
///
/// Выбрать можно только `statuses` (`IntakeTarget.statuses`): в анкете
/// готового дела — один целевой статус (D84).
class StatusBloc extends BaseBloc<StatusEvent, StatusState>
    with UiCommands<IntakeStepCommand> {
  StatusBloc({
    required this._session,
    required this._saveStatus,
    required this._clock,
    this._statuses = IntakeTarget.allStatuses,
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

  /// Статусы, которые можно выбрать.
  final List<EnforcementStatus> _statuses;

  /// Шаги, ответы которых теряются при смене статуса.
  static const Set<IntakeStep> _dependentSteps = <IntakeStep>{
    IntakeStep.enforcement,
    IntakeStep.debtor,
    IntakeStep.submissions,
  };

  Future<void> _onEvent(StatusEvent event, Emitter<StatusState> emit) async {
    switch (event) {
      case StatusSelectedEvent(:final status):
        if (!_statuses.contains(status)) return;

        final form = state.form.withStatus(status);
        _session.keep(form);
        emit(
          state.copyWith(
            form: form,
            errors: {...state.errors}
              ..remove(StatusField.status)
              ..remove(form.showsWritSent ? null : StatusField.writSent),
          ),
        );
      case StatusWritSentSelectedEvent(:final isSent):
        final form = state.form.withWritSent(isSent: isSent);
        _session.keep(form);
        emit(state.edited(form, field: StatusField.writSent));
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

    if (_needsStatusConfirm(_session.draft)) {
      addUiCommand(const IntakeConfirmStatusChangeCommand());

      return;
    }
    if (_needsWritAnswerConfirm(_session.draft)) {
      addUiCommand(const IntakeConfirmWritAnswerChangeCommand());

      return;
    }

    await _save(emit);
  }

  /// Шагов нет в новом маршруте — введённое на них забывается: иначе
  /// стёртые в черновике ответы вернулись бы вместе с шагом (D73, D84).
  void _forgetHiddenForms(IntakeDraft draft) {
    final route = draft.route;
    if (!route.contains(IntakeStep.debtor)) _session.forget<DebtorForm>();
    if (!route.contains(IntakeStep.parties)) _session.forget<PartiesForm>();
    if (!route.contains(IntakeStep.writ)) _session.forget<WritForm>();
  }

  /// Анкета готового дела: ответ о листе сменился — «Подача листа»
  /// в черновике вернулась к значениям дела, введённое на S4.4 в этой
  /// анкете забывается (D84).
  void _forgetCaseWritBranch(IntakeDraft saved, IntakeDraft draft) {
    if (_session.caseBaseline != null &&
        saved.enforcement.writSent != draft.enforcement.writSent) {
      _session.forget<EnforcementForm>();
    }
  }

  /// «Отмена» в диалоге: статус не меняется — чип возвращается к статусу
  /// черновика, а введённое забывается и в сессии (ревью AG-0034).
  void _restoreSaved(Emitter<StatusState> emit) {
    final form = StatusForm.fromDraft(_session.draft);
    _session.keep(form);
    emit(StatusState(form: form));
  }

  bool _needsStatusConfirm(IntakeDraft draft) {
    final saved = draft.enforcement.status;
    final isChosen = saved != null && saved != EnforcementStatus.unknown;

    return isChosen &&
        saved != state.form.status &&
        draft.completedSteps.any(_dependentSteps.contains);
  }

  /// Ответ о листе меняет маршрут «не возбуждено» (D84) — диалог, только
  /// если смена сотрёт пройденное (`IntakeDraft.withWritSentChanged`):
  /// - пройден шаг, которого нет в новом маршруте («Нет» → «Да» — стороны
  ///   и ИД);
  /// - пройдена «Подача листа», а её ветка меняется («Да» ↔ не «Да»:
  ///   способ и дата или ОСП и «Что известно…»).
  ///
  /// Первый ответ «Нет» после черновика без ответа (черновик до AG-0048
  /// с пройденными сторонами) маршрута не меняет и ничего не стирает —
  /// без диалога (ревью AG-0048). В анкете готового дела стороны и ИД
  /// не стираются (`IntakeDraft.withWritSentChanged`) — диалог только
  /// при пройденной «Подаче листа».
  bool _needsWritAnswerConfirm(IntakeDraft draft) {
    final form = state.form;
    final saved = draft.enforcement.writSent;
    if (draft.enforcement.status != EnforcementStatus.notOpened ||
        form.status != EnforcementStatus.notOpened ||
        saved == form.writSent) {
      return false;
    }

    final route = form.route;
    final dropsSteps =
        _session.caseBaseline == null &&
        draft.completedSteps.any(
          (step) => step != IntakeStep.status && !route.contains(step),
        );
    final changesDelivery =
        (saved ?? false) != (form.writSent ?? false) &&
        draft.isCompleted(IntakeStep.enforcement);

    return dropsSteps || changesDelivery;
  }

  Future<void> _save(Emitter<StatusState> emit) async {
    final status = state.form.status;
    if (status == null || state.isSaving) return;

    emit(state.copyWith(isSaving: true));
    final saved = _session.draft;
    final result = await _saveStatus(
      SaveIntakeStatusParams(
        draft: saved,
        status: status,
        writSent: state.form.writSent,
        caseBaseline: _session.caseBaseline,
      ),
    );
    if (isClosed) return;

    emit(state.copyWith(isSaving: false));
    result.fold(
      onSuccess: (draft) {
        _session.draft = draft;
        _forgetHiddenForms(draft);
        _forgetCaseWritBranch(saved, draft);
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
