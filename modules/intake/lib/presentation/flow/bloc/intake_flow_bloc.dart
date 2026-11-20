import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/case_edit_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_route.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/intake_target.dart';
import 'package:intake/domain/entities/sync_outcome.dart';
import 'package:intake/domain/services/intake_sync_service.dart';
import 'package:intake/domain/usecases/load_case_edit_draft_use_case.dart';
import 'package:intake/domain/usecases/read_intake_draft_use_case.dart';
import 'package:intake/domain/usecases/submit_case_edit_use_case.dart';
import 'package:intake/domain/usecases/sync_intake_draft_use_case.dart';
import 'package:intake/presentation/flow/intake_session.dart';

part 'intake_flow_command.dart';
part 'intake_flow_event.dart';
part 'intake_flow_state.dart';

/// Анкета целиком — от входа до выхода (S4.1–S4.6), одним экраном
/// (D55): шаг, направление перехода и кнопка оболочки живут здесь.
///
/// - Вход: черновик из хранилища → [IntakeSession], шаг — тот, где человек
///   остановился (`IntakeDraft.resumeStep`: без статуса — шаг статуса, без
///   суммы долга — не дальше S4.4, без пройденного S4.6 — не дальше него),
///   без анимации. Черновика нет — шаг статуса.
/// - Анкета готового дела ([IntakeCaseEdit], D84): вход — загрузка дела
///   (спиннер; не загрузилось — «Повторить»), анкета открывается на шаге
///   статуса с новым статусом; после последнего шага — один патч
///   (`SubmitCaseEditUseCase`), удачно — ситуация по делу. Повторов
///   отправки (D45) у правки нет.
/// - Шаги — по маршруту статуса и ответа о листе (`IntakeRoute`, D73, D84):
///   после сохранения шага маршрут перечитывается из сессии — шаг статуса
///   мог его сменить.
/// - Кнопка оболочки → команда телу шага; сохранённый шаг → следующий
///   по маршруту, последний (S4.5 или S4.4 в короткой ветке) → ситуация.
///   «Назад» — предыдущий шаг, с первого — выход.
/// - Пока шаг сохраняется или уходит патч правки, кнопка и «назад»
///   не работают: двойное нажатие не проскочит шаг, а «назад» не бросит
///   сохранение на полпути.
/// - Повтор отправки нового дела — на входе и на выходе (D45): больше его
///   никто не зовёт, на старте приложения скоупа анкеты нет.
/// - Исходы отправки экран не показывает, кроме одного: дело удалено
///   с другого устройства ([SyncCaseGone]) — диалог и выход из анкеты.
///   Черновик к этому моменту уже стёрт сервисом отправки.
class IntakeFlowBloc extends BaseBloc<IntakeFlowEvent, IntakeFlowState>
    with UiCommands<IntakeFlowCommand> {
  IntakeFlowBloc({
    required this._readDraft,
    required this._syncDraft,
    required IntakeSyncService syncService,
    required this._session,
    required this._loadCaseDraft,
    required this._submitCaseEdit,
    this._target = IntakeTarget.newCase,
  }) : super(const IntakeFlowState()) {
    on<IntakeFlowEvent>(_onEvent);

    subscriptions.add(
      syncService.outcomes
          .where((outcome) => outcome is SyncCaseGone)
          .listen((_) => add(const _IntakeFlowCaseGoneEvent())),
    );
  }

  final ReadIntakeDraftUseCase _readDraft;
  final SyncIntakeDraftUseCase _syncDraft;
  final IntakeSession _session;
  final LoadCaseEditDraftUseCase _loadCaseDraft;
  final SubmitCaseEditUseCase _submitCaseEdit;
  final IntakeTarget _target;

  Future<void> _onEvent(
    IntakeFlowEvent event,
    Emitter<IntakeFlowState> emit,
  ) async {
    switch (event) {
      case IntakeFlowStartedEvent() || IntakeLoadRetriedEvent():
        await _onStarted(emit);
      case IntakeActionTappedEvent():
        _onActionTapped();
      case IntakeBackRequestedEvent():
        _onBackRequested(emit);
      case IntakeStepSavedEvent(:final step):
        await _onStepSaved(emit, step);
      case IntakeFinishedEvent():
        await _finish(emit);
      case IntakeEditRetriedEvent():
        await _finish(emit);
      case IntakeStepChromeChangedEvent(:final step, :final chrome):
        if (step == state.step) emit(state.copyWith(chrome: chrome));
      case _IntakeFlowCaseGoneEvent():
        _onCaseGone(emit);
    }
  }

  Future<void> _onStarted(Emitter<IntakeFlowState> emit) async {
    switch (_target) {
      case IntakeNewCase():
        await _openSaved(emit);
      case IntakeCaseEdit(:final caseId, :final status):
        await _openCase(emit, caseId: caseId, status: status);
    }
  }

  Future<void> _openSaved(Emitter<IntakeFlowState> emit) async {
    final result = await _readDraft(const EmptyUseCaseParams());
    if (isClosed) return;

    // Битый черновик, чужая установка и сбой чтения репозиторий уже отдал
    // как «черновика нет» (D45) — ошибка здесь только баг.
    final draft = result.fold(
      onSuccess: (draft) => draft,
      onFailure: onFailure,
    );
    if (state.status == IntakeFlowStatus.caseGone) return;

    _open(emit, draft ?? const IntakeDraft(), draft?.resumeStep);
    _retrySync();
  }

  /// Анкета готового дела (D84): дело с сервера, статус — новый.
  Future<void> _openCase(
    Emitter<IntakeFlowState> emit, {
    required String caseId,
    required EnforcementStatus status,
  }) async {
    emit(const IntakeFlowState());
    final result = await _loadCaseDraft(
      LoadCaseEditDraftParams(caseId: caseId, status: status),
    );
    if (isClosed) return;

    result.fold(
      onSuccess: (CaseEditDraft loaded) => _open(
        emit,
        loaded.draft,
        IntakeStep.status,
        caseBaseline: loaded.baseline,
      ),
      onFailure: (AppFailure failure) => switch (failure) {
        CaseNotFoundFailure() => _onCaseGone(emit),
        NoConnectionFailure() => emit(
          state.copyWith(
            status: IntakeFlowStatus.loadFailed,
            loadError: IntakeLoadError.offline,
          ),
        ),
        _ => emit(
          state.copyWith(
            status: IntakeFlowStatus.loadFailed,
            loadError: IntakeLoadError.server,
          ),
        ),
      },
    );
  }

  /// [caseBaseline] — дело, каким оно пришло на входе в правку: патч
  /// правки — разница с ним (D84). У нового дела — `null`.
  void _open(
    Emitter<IntakeFlowState> emit,
    IntakeDraft draft,
    IntakeStep? step, {
    IntakeDraft? caseBaseline,
  }) {
    _session.restore(draft, caseBaseline: caseBaseline);
    emit(
      state
          .moveTo(
            step ?? IntakeStep.status,
            IntakeStepDirection.none,
            enforcementStatus: draft.enforcement.status,
            writSent: draft.enforcement.writSent,
          )
          .copyWith(status: IntakeFlowStatus.opened),
    );
  }

  bool get _isIdle => state.status == IntakeFlowStatus.opened && !state.isBusy;

  void _onActionTapped() {
    if (!_isIdle) return;

    addUiCommand(IntakeSubmitStepCommand(state.step));
  }

  void _onBackRequested(Emitter<IntakeFlowState> emit) {
    if (state.isBusy) return;

    final previous = state.savedRoute.previous(state.step);
    if (previous == null || state.status != IntakeFlowStatus.opened) {
      addUiCommand(const IntakeLeaveCommand());

      return;
    }

    emit(
      state.moveTo(
        previous,
        IntakeStepDirection.backward,
        enforcementStatus: state.enforcementStatus,
        writSent: state.writSent,
      ),
    );
  }

  /// После последнего шага маршрута — ситуация: в короткой ветке это S4.4
  /// (S4.5 уходит к ситуации своей командой — `IntakeFinishedEvent`).
  Future<void> _onStepSaved(
    Emitter<IntakeFlowState> emit,
    IntakeStep step,
  ) async {
    if (step != state.step) return;

    final draft = _session.draft;
    final next = draft.route.next(step);
    if (next == null) {
      await _finish(emit);

      return;
    }

    emit(
      state.moveTo(
        next,
        IntakeStepDirection.forward,
        enforcementStatus: draft.enforcement.status,
        writSent: draft.enforcement.writSent,
      ),
    );
  }

  /// Конец анкеты. Новое дело — сразу ситуация: дело создаст отправка или
  /// S5 (D51). Готовое дело — сначала один патч (D84).
  Future<void> _finish(Emitter<IntakeFlowState> emit) async {
    final target = _target;
    if (target is! IntakeCaseEdit) {
      addUiCommand(const IntakeOpenSituationCommand());

      return;
    }
    // Дело ещё не загрузилось — шагов нет, и до конца маршрута не дойти.
    final baseline = _session.caseBaseline;
    if (baseline == null || state.isSubmitting) return;

    emit(state.copyWith(isSubmitting: true));
    final result = await _submitCaseEdit(
      SubmitCaseEditParams(
        caseId: target.caseId,
        baseline: baseline,
        draft: _session.draft,
      ),
    );
    if (isClosed) return;

    emit(state.copyWith(isSubmitting: false));
    result.fold(
      onSuccess: (_) => addUiCommand(const IntakeOpenSituationCommand()),
      onFailure: (AppFailure failure) => switch (failure) {
        CaseNotFoundFailure() => _onCaseGone(emit),
        CaseArchivedFailure() => addUiCommand(
          const IntakeEditCaseArchivedCommand(),
        ),
        // 401 разбирают `AuthInterceptor` и `SessionExpiredHandler`.
        UnauthorizedFailure(statusCode: 401) ||
        RequestCancelledFailure() => null,
        NoConnectionFailure() => addUiCommand(
          const IntakeEditFailedCommand(isOffline: true, canRetry: true),
        ),
        FieldValidationFailure() => addUiCommand(
          const IntakeEditFailedCommand(isOffline: false, canRetry: false),
        ),
        _ => addUiCommand(
          const IntakeEditFailedCommand(isOffline: false, canRetry: true),
        ),
      },
    );
  }

  /// Диалог — один раз: исходы приходят от каждой отправки, а их может
  /// быть несколько подряд (вход, шаг, повтор).
  void _onCaseGone(Emitter<IntakeFlowState> emit) {
    if (state.status == IntakeFlowStatus.caseGone) return;

    emit(state.copyWith(status: IntakeFlowStatus.caseGone));
    addUiCommand(const IntakeCaseGoneCommand());
  }

  /// Отправить то, что не ушло раньше. Не ждём: анкета сеть не ждёт,
  /// исход придёт в `outcomes`. У правки готового дела отправки нет.
  void _retrySync() {
    if (_target is! IntakeNewCase) return;

    unawaited(Future<void>.sync(() => _syncDraft(const EmptyUseCaseParams())));
  }

  @override
  Future<void> close() {
    // Выход из анкеты — второй повтор (D45), даже если вход не успел
    // дочитать черновик. Дело удалено — слать нечего.
    if (state.status != IntakeFlowStatus.caseGone) _retrySync();

    return super.close();
  }
}
