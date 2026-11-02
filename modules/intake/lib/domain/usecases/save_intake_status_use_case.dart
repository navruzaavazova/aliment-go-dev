import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/repository_interfaces/intake_draft_repository.dart';
import 'package:intake/domain/services/intake_sync_service.dart';

/// Конец шага статуса производства (D73): статус — в черновик, шаг —
/// пройденным, указатель — на следующий шаг маршрута нового статуса,
/// отправка — фоном, как у `SaveIntakeStepUseCase`.
///
/// Статус сменился — черновик собирается `IntakeDraft.withStatusChanged`
/// и пишется с заменой набора пройденных шагов: S4.6 и подачи из него
/// уходят, если их нет в новом маршруте. Только здесь набор сужается;
/// обычное сохранение шага его объединяет. Тот же статус — черновик
/// не трогается, только шаг становится пройденным.
///
/// Возвращает записанный черновик — сессия анкеты держит его последним
/// сохранённым. Не записался — `IntakeDraftNotSavedFailure`.
class SaveIntakeStatusUseCase
    extends UseCase<IntakeDraft, SaveIntakeStatusParams> {
  const SaveIntakeStatusUseCase({
    required this._draftRepository,
    required this._syncService,
  });

  final IntakeDraftRepository _draftRepository;
  final IntakeSyncService _syncService;

  @override
  Future<IntakeDraft> makeRequest(SaveIntakeStatusParams params) async {
    final current = params.draft;
    final isChanged = current.enforcement.status != params.status;
    final changed = isChanged
        ? current.withStatusChanged(params.status)
        : current;
    final draft = changed.copyWith(
      step: changed.route.next(IntakeStep.status) ?? IntakeStep.status,
      completedSteps: {...changed.completedSteps, IntakeStep.status},
    );

    await _draftRepository.save(draft, replaceCompletedSteps: isChanged);

    // Намеренно без await: анкета не ждёт сеть (D45).
    unawaited(_syncService.sync());

    return draft;
  }
}

class SaveIntakeStatusParams extends Equatable {
  const SaveIntakeStatusParams({required this.draft, required this.status});

  /// Последний сохранённый черновик анкеты.
  final IntakeDraft draft;

  final EnforcementStatus status;

  @override
  List<Object?> get props => [draft, status];
}
