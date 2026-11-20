/// Эндпоинты истории. Контракт — `docs/api/openapi.yaml`, тег `history`.
///
/// Код — по `listCaseEvents` (`proposed`, AG-0033) и `markDocumentsPrepared`
/// (`proposed`, AG-0046). Лента всех дел (`listTurnDigests`) — по кадрам
/// дизайнера, кода пока нет (followups §26).
abstract final class HistoryUrls {
  static String events(String caseId) => '/api/v1/cases/$caseId/events';

  static String preparedDocuments(String caseId) =>
      '/api/v1/cases/$caseId/prepared-documents';
}
