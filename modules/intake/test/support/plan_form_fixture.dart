import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';

import 'catalog_fixture.dart';

/// Отметка подачи из плана (AG-0022): документ шага 2, срок — 16 рабочих
/// дней с вручения. «Сегодня» в тестах — 20.09.2026 (воскресенье):
/// 16-й рабочий день после него — 12.10.2026.
abstract final class PlanFormFixture {
  static const caseId = 'case-1';

  static const deadline = Deadline(
    kind: DeadlineKind.workingDays,
    value: 16,
    from: DeadlineFrom.delivery,
    submissionTemplateId: 'pet_debt_calc',
  );

  static final dueFromToday = DateTime(2026, 10, 12);

  /// План построен 15.09.2026 (местное время).
  static final planCreatedAt = DateTime(2026, 9, 15, 10);

  static SubmissionFormArgs args({
    Deadline? deadline = deadline,
    int? stepNumber = 2,
    String? stepTitle = 'Базовые ходатайства',
    DateTime? planCreatedAt,
  }) => SubmissionFormArgs.fromPlan(
    item: CatalogFixture.calc,
    plan: SubmissionPlanContext(
      caseId: caseId,
      stepNumber: stepNumber,
      stepTitle: stepTitle,
      deadline: deadline,
      planCreatedAt: planCreatedAt ?? PlanFormFixture.planCreatedAt,
    ),
  );

  /// Подача, которую форма отправляет по умолчанию: лично, сегодня.
  static Submission get sent => caseEntity.facts.submissions.single;

  static final caseEntity = Case(
    id: caseId,
    title: 'Дело о взыскании алиментов',
    status: CaseStatus.active,
    planStatus: PlanStatus.actual,
    createdAt: DateTime.utc(2026, 9),
    updatedAt: DateTime.utc(2026, 9, 20),
    facts: Facts(
      submissions: [
        Submission(
          templateId: CatalogFixture.calc.id,
          submittedAt: DateTime(2026, 9, 20),
          deliveredAt: DateTime(2026, 9, 20),
          channel: SubmissionChannel.inPerson,
        ),
      ],
    ),
  );
}
