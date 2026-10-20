import 'package:alimony_core/alimony_core.dart';

/// Текущий план дела (D68). Ошибки — `AppFailure`, как у `CaseRepository`.
abstract interface class PlanRepository {
  /// `GET /api/v1/cases/{case_id}/plan` — последняя версия плана (D14).
  ///
  /// `404 plan_not_found` — `PlanNotFoundFailure`: плана нет (черновик или
  /// `stop`). `404 case_not_found` — `CaseNotFoundFailure`.
  Future<Plan> getPlan({required String caseId});
}
