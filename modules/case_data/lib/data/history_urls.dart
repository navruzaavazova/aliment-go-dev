/// Эндпоинты истории. Контракт — `docs/api/openapi.yaml`, тег `history`.
///
/// Код — по `listCaseEvents` (`proposed`, AG-0033). Лента всех дел
/// (`listTurnDigests`) — по кадрам дизайнера, кода пока нет (followups §26).
abstract final class HistoryUrls {
  static String events(String caseId) => '/api/v1/cases/$caseId/events';
}
