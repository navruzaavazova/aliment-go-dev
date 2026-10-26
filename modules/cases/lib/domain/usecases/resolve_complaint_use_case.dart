import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/complaint_target.dart';
import 'package:core_contracts/core_contracts.dart';

/// «Открыть жалобу» из «Сейчас» (D68): `next_action` знает только жалобу
/// и есть ли она в плане. Шаг для S9 «в плане» берётся из `getPlan`; план
/// не пришёл или шага с жалобой нет — S9 «из каталога». Исключений нет:
/// жалоба открывается всегда.
class ResolveComplaintUseCase extends UseCase<ComplaintTarget, NowComplaint> {
  const ResolveComplaintUseCase({required this._planRepository});

  final PlanRepository _planRepository;

  @override
  Future<ComplaintTarget> makeRequest(NowComplaint params) async {
    final fromCatalog = ComplaintTarget(
      caseId: params.caseId,
      templateId: params.templateId,
      turnId: params.turnId,
    );
    if (!params.inPlan) return fromCatalog;

    try {
      final plan = await _planRepository.getPlan(caseId: params.caseId);

      for (final step in plan.steps) {
        if (!step.documents.contains(params.templateId)) continue;

        return ComplaintTarget(
          caseId: params.caseId,
          templateId: params.templateId,
          turnId: plan.turnId,
          step: ComplaintStep(
            number: step.n,
            title: step.title,
            deadline: step.deadline,
            planCreatedAt: plan.createdAt,
          ),
        );
      }
    } on AppFailure {
      // Без плана жалоба всё равно открывается — шаблоном каталога.
    }

    return fromCatalog;
  }
}

/// Жалоба из `NextAction`: дело, шаблон, есть ли в плане и ход плана.
class NowComplaint {
  const NowComplaint({
    required this.caseId,
    required this.templateId,
    required this.inPlan,
    this.turnId,
  });

  final String caseId;
  final String templateId;
  final bool inPlan;
  final String? turnId;
}
