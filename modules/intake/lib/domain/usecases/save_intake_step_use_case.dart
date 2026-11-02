import 'dart:async';

import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_mode.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/repository_interfaces/intake_draft_repository.dart';
import 'package:intake/domain/services/intake_sync_service.dart';

/// Конец шага анкеты: шаг помечается пройденным, черновик — в локальное
/// хранилище, отправка — фоном.
///
/// Шаг блокируется только локальной записью (D45): не записалось —
/// `IntakeDraftNotSavedFailure`, экран показывает «Не удалось сохранить
/// черновик», и это единственная ошибка сохранения, которую человек видит.
/// Отправка в этом случае не запускается. Отправку он не ждёт; её исход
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
    final step = params.step;
    final pointer = switch (params.mode) {
      // Анкета идёт дальше; после последнего шага — ситуация, указатель
      // остаётся на нём.
      IntakeMode.survey => params.draft.route.next(step) ?? step,
      // Правка блока из S3 не двигает место, где человек остановился в анкете.
      IntakeMode.editBlock =>
        (await _draftRepository.read())?.step ?? params.draft.step,
    };

    await _draftRepository.save(
      params.draft.copyWith(
        step: pointer,
        completedSteps: {...params.draft.completedSteps, step},
      ),
    );

    // Намеренно без await: анкета не ждёт сеть. Черновик сервис перечитает
    // из хранилища сам, исход отправки уйдёт в `outcomes`.
    unawaited(_syncService.sync());
  }
}

class SaveIntakeStepParams extends Equatable {
  const SaveIntakeStepParams({
    required this.draft,
    required this.step,
    this.mode = IntakeMode.survey,
  });

  /// Черновик с полями, заполненными на этом шаге.
  final IntakeDraft draft;

  /// Шаг, который человек завершил «Дальше» или «Сохранить» — он становится
  /// пройденным (D44).
  final IntakeStep step;

  final IntakeMode mode;

  @override
  List<Object?> get props => [draft, step, mode];
}
