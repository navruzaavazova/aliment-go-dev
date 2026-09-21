import 'package:core_contracts/core_contracts.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/failures/intake_failure.dart';
import 'package:intake/domain/usecases/save_intake_step_use_case.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:intake/presentation/shared/intake_step_form.dart';

/// Сохранение шага по «Дальше» — общее для пяти блоков шагов.
///
/// Берёт последний сохранённый черновик из [IntakeSession], заменяет в нём
/// секцию шага формой и отдаёт в `SaveIntakeStepUseCase`: `case_id` экран
/// не знает, отправка идёт фоном (D45). Записалось — черновик становится
/// последним сохранённым в сессии.
///
/// Режим всегда `survey`: правка одного блока из S3 (`editBlock`) придёт
/// с модулем «Дело».
class IntakeStepSaver {
  const IntakeStepSaver({
    required this._saveStep,
    required this._session,
  });

  final SaveIntakeStepUseCase _saveStep;
  final IntakeSession _session;

  /// `true` — шаг сохранён; `false` — черновик не записался
  /// (`IntakeDraftNotSavedFailure`), экран показывает тост и остаётся.
  /// Прочие ошибки — баг, а не состояние экрана: пробрасываются.
  ///
  /// Без [form] — шаг без полей (S4.5 пустым): сохраняется черновик как есть,
  /// шаг помечается пройденным.
  Future<bool> save(IntakeStep step, [IntakeStepForm<Object>? form]) async {
    final saved = _session.draft;
    final draft = form?.applyTo(saved) ?? saved;
    final result = await _saveStep(
      SaveIntakeStepParams(draft: draft, step: step),
    );

    return result.fold(
      onSuccess: (_) {
        _session.draft = draft.copyWith(
          completedSteps: {...draft.completedSteps, step},
        );

        return true;
      },
      onFailure: (AppFailure failure) => switch (failure) {
        IntakeDraftNotSavedFailure() => false,
        _ => throw failure,
      },
    );
  }
}
