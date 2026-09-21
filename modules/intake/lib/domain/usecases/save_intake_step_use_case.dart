import 'dart:async';

import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/repository_interfaces/intake_draft_repository.dart';
import 'package:intake/domain/services/intake_sync_service.dart';

/// Конец шага анкеты: черновик — в локальное хранилище, отправка — фоном.
///
/// Шаг блокируется только локальной записью (D45): не записалось — экран
/// показывает «Не удалось сохранить черновик», и это единственная ошибка
/// сохранения, которую человек видит. Отправку он не ждёт; её исход
/// приходит в `IntakeSyncService.outcomes`.
class SaveIntakeStepUseCase extends UseCase<void, SaveIntakeStepParams> {
  const SaveIntakeStepUseCase({
    required this._draftRepository,
    required this._syncService,
  });

  final IntakeDraftRepository _draftRepository;
  final IntakeSyncService _syncService;

  @override
  Future<void> makeRequest(SaveIntakeStepParams params) async {
    final draft = params.draft.copyWith(
      step: params.nextStep,
      hasPendingChanges: true,
    );

    await _draftRepository.save(draft);

    // Намеренно без await: анкета не ждёт сеть. Сервис сам сохранит
    // `case_id` и снимет флаг, а исход отправки уйдёт в `outcomes`.
    unawaited(_syncService.sync(draft));
  }
}

class SaveIntakeStepParams extends Equatable {
  const SaveIntakeStepParams({required this.draft, required this.nextStep});

  /// Черновик с полями, заполненными на этом шаге.
  final IntakeDraft draft;

  /// Куда идём: следующий шаг анкеты или тот же самый, если это правка
  /// одного блока из хаба S3.
  final IntakeStep nextStep;

  @override
  List<Object?> get props => [draft, nextStep];
}
