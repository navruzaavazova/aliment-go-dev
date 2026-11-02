import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_route.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/sync_outcome.dart';
import 'package:intake/domain/services/intake_sync_service.dart';
import 'package:intake/domain/usecases/read_intake_draft_use_case.dart';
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
/// - Шаги — по маршруту статуса (`IntakeRoute`, D73): после сохранения шага
///   маршрут перечитывается из сессии — шаг статуса мог его сменить.
/// - Кнопка оболочки → команда телу шага; сохранённый шаг → следующий
///   по маршруту, последний (S4.5 или S4.4 в короткой ветке) → ситуация.
///   «Назад» — предыдущий шаг, с первого — выход.
/// - Пока шаг сохраняется, кнопка и «назад» не работают: двойное нажатие
///   не проскочит шаг, а «назад» не бросит сохранение на полпути.
/// - Повтор отправки — на входе и на выходе (D45): больше его никто
///   не зовёт, на старте приложения скоупа анкеты нет.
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

  Future<void> _onEvent(
    IntakeFlowEvent event,
    Emitter<IntakeFlowState> emit,
  ) async {
    switch (event) {
      case IntakeFlowStartedEvent():
        await _onStarted(emit);
      case IntakeActionTappedEvent():
        _onActionTapped();
      case IntakeBackRequestedEvent():
        _onBackRequested(emit);
      case IntakeStepSavedEvent(:final step):
        _onStepSaved(emit, step);
      case IntakeFinishedEvent():
        addUiCommand(const IntakeOpenSituationCommand());
      case IntakeStepChromeChangedEvent(:final step, :final chrome):
        if (step == state.step) emit(state.copyWith(chrome: chrome));
      case _IntakeFlowCaseGoneEvent():
        _onCaseGone(emit);
    }
  }

  Future<void> _onStarted(Emitter<IntakeFlowState> emit) async {
    final result = await _readDraft(const EmptyUseCaseParams());
    if (isClosed) return;

    // Битый черновик, чужая установка и сбой чтения репозиторий уже отдал
    // как «черновика нет» (D45) — ошибка здесь только баг.
    final draft = result.fold(
      onSuccess: (draft) => draft,
      onFailure: onFailure,
    );
    if (state.status == IntakeFlowStatus.caseGone) return;

    _session.restore(draft ?? const IntakeDraft());
    emit(
      state
          .moveTo(
            draft?.resumeStep ?? IntakeStep.status,
            IntakeStepDirection.none,
            enforcementStatus: _session.draft.enforcement.status,
          )
          .copyWith(status: IntakeFlowStatus.opened),
    );
    _retrySync();
  }

  bool get _isIdle =>
      state.status == IntakeFlowStatus.opened && !state.chrome.isSaving;

  void _onActionTapped() {
    if (!_isIdle) return;

    addUiCommand(IntakeSubmitStepCommand(state.step));
  }

  void _onBackRequested(Emitter<IntakeFlowState> emit) {
    if (state.chrome.isSaving) return;

    final previous = state.route.previous(state.step);
    if (previous == null || state.status != IntakeFlowStatus.opened) {
      addUiCommand(const IntakeLeaveCommand());

      return;
    }

    emit(
      state.moveTo(
        previous,
        IntakeStepDirection.backward,
        enforcementStatus: state.enforcementStatus,
      ),
    );
  }

  /// После последнего шага маршрута — ситуация: в короткой ветке это S4.4
  /// (S4.5 уходит к ситуации своей командой — `IntakeFinishedEvent`).
  void _onStepSaved(Emitter<IntakeFlowState> emit, IntakeStep step) {
    if (step != state.step) return;

    final status = _session.draft.enforcement.status;
    final next = IntakeRoute.of(status).next(step);
    if (next == null) {
      addUiCommand(const IntakeOpenSituationCommand());

      return;
    }

    emit(
      state.moveTo(
        next,
        IntakeStepDirection.forward,
        enforcementStatus: status,
      ),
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
  /// исход придёт в `outcomes`.
  void _retrySync() => unawaited(
    Future<void>.sync(() => _syncDraft(const EmptyUseCaseParams())),
  );

  @override
  Future<void> close() {
    // Выход из анкеты — второй повтор (D45), даже если вход не успел
    // дочитать черновик. Дело удалено — слать нечего.
    if (state.status != IntakeFlowStatus.caseGone) _retrySync();

    return super.close();
  }
}
