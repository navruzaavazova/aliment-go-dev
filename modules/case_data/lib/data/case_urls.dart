/// Эндпоинты дела. Контракт — `docs/api/openapi.yaml`, тег `cases`.
///
/// В `x-status: proposed` (AG-0009, ждёт подтверждения бэкенда) только эти два:
/// по ним и написан код. Остальные эндпоинты `cases` — `draft`, набросок,
/// и кода по ним нет (D36); они переходят в `proposed` в задачах своих фич.
abstract final class CaseUrls {
  static const cases = '/api/v1/cases';

  static String facts(String caseId) => '/api/v1/cases/$caseId/facts';
}
