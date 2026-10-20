/// Эндпоинты дела. Контракт — `docs/api/openapi.yaml`, тег `cases`.
///
/// В `x-status: proposed` (ждут подтверждения бэкенда) только эти: создание
/// и патч фактов (AG-0009), дело целиком (AG-0015), отметка подачи
/// (AG-0022), правка и удаление подачи (AG-0023), список дел (AG-0029).
/// По ним и написан код. Остальные эндпоинты `cases` — `draft`,
/// набросок, и кода по ним нет (D36); они переходят в `proposed` в задачах
/// своих фич.
abstract final class CaseUrls {
  static const cases = '/api/v1/cases';

  static String caseById(String caseId) => '/api/v1/cases/$caseId';

  static String facts(String caseId) => '/api/v1/cases/$caseId/facts';

  static String submissions(String caseId) =>
      '/api/v1/cases/$caseId/submissions';

  static String submission(String caseId, String submissionId) =>
      '/api/v1/cases/$caseId/submissions/$submissionId';
}
