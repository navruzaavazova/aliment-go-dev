/// Эндпоинты хода. Контракт — `docs/api/openapi.yaml`, тег `turns`.
///
/// Код — по `createTurn`, `getTurn` и `cancelTurn` (AG-0011, AG-0013);
/// `listTurns` — `draft`, кода нет.
abstract final class TurnUrls {
  static String turns(String caseId) => '/api/v1/cases/$caseId/turns';

  static String turn(String caseId, String turnId) =>
      '${turns(caseId)}/$turnId';

  static String cancel(String caseId, String turnId) =>
      '${turn(caseId, turnId)}/cancel';
}
