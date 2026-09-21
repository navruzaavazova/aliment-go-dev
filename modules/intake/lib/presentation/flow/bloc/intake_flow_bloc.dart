import 'dart:async';

import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/sync_outcome.dart';
import 'package:intake/domain/services/intake_sync_service.dart';
import 'package:intake/domain/usecases/read_intake_draft_use_case.dart';
import 'package:intake/domain/usecases/sync_intake_draft_use_case.dart';
import 'package:intake/presentation/flow/intake_session.dart';

part 'intake_flow_command.dart';
part 'intake_flow_event.dart';
part 'intake_flow_state.dart';

/// Анкета целиком — от входа до выхода (S4.1–S4.5).
///
/// - Вход: черновик из хранилища → [IntakeSession], команда открыть шаги
///   до того, где человек остановился. Черновика нет — S4.1.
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
    emit(state.copyWith(status: IntakeFlowStatus.opened));
    addUiCommand(IntakeOpenStepsCommand(draft?.step ?? IntakeStep.parties));
    _retrySync();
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
