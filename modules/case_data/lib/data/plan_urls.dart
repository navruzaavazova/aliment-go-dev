/// Эндпоинты плана. Контракт — `docs/api/openapi.yaml`, тег `plan`.
///
/// Код — по `getPlan` (`proposed`, AG-0029) и `getPlanVersion` (`proposed`,
/// AG-0033, тег `history`).
abstract final class PlanUrls {
  static String plan(String caseId) => '/api/v1/cases/$caseId/plan';

  static String version(String caseId, int version) =>
      '/api/v1/cases/$caseId/plans/$version';
}
