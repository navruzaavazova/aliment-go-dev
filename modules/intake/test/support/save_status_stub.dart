import 'package:alimony_core/alimony_core.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/usecases/save_intake_status_use_case.dart';

/// Черновик, который записал бы `SaveIntakeStatusUseCase`: статус и ответ
/// о листе со стиранием скрытого, шаг статуса пройден, указатель — дальше
/// по маршруту (D73, D84).
IntakeDraft savedStatusDraft(SaveIntakeStatusParams params) {
  final draft = params.draft;
  final withStatus = draft.enforcement.status == params.status
      ? draft
      : draft.withStatusChanged(params.status);
  final writSent = params.status == EnforcementStatus.notOpened
      ? params.writSent
      : null;
  final changed = withStatus.enforcement.writSent == writSent
      ? withStatus
      : withStatus.withWritSentChanged(
          writSent: writSent,
          caseBaseline: params.caseBaseline,
        );

  return changed.copyWith(
    step: changed.route.next(IntakeStep.status) ?? IntakeStep.status,
    completedSteps: {...changed.completedSteps, IntakeStep.status},
  );
}
