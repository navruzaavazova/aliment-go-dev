import 'package:alimony_core/alimony_core.dart';

/// План дела: текущий (D68) и прежние версии (D72). Ошибки — `AppFailure`, как у `CaseRepository`.
abstract interface class PlanRepository {
  /// `GET /api/v1/cases/{case_id}/plan` — последняя версия плана (D14).
  ///
  /// `404 plan_not_found` — `PlanNotFoundFailure`: плана нет (черновик или
  /// `stop`). `404 case_not_found` — `CaseNotFoundFailure`.
  Future<Plan> getPlan({required String caseId});

  /// `GET /api/v1/cases/{case_id}/plans/{version}` — версия плана для S8
  /// в архиве (D72). `404 plan_not_found` — `PlanNotFoundFailure`: такой
  /// версии нет. `404 case_not_found` — `CaseNotFoundFailure`.
  Future<Plan> getPlanVersion({required String caseId, required int version});
}
