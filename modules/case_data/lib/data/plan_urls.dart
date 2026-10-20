/// Эндпоинты плана. Контракт — `docs/api/openapi.yaml`, тег `plan`.
///
/// Код — по `getPlan` (`proposed`, AG-0029); история планов — `draft`,
/// кода нет (D36).
abstract final class PlanUrls {
  static String plan(String caseId) => '/api/v1/cases/$caseId/plan';
}
