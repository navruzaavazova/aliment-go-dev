/// Эндпоинты хода. Контракт — `docs/api/openapi.yaml`, тег `turns`.
///
/// Код — только по `createTurn` (AG-0011). `getTurn` и `cancelTurn` —
/// тоже `proposed`, их код приходит с S6 (AG-0013); `listTurns` — `draft`.
abstract final class TurnUrls {
  static String turns(String caseId) => '/api/v1/cases/$caseId/turns';
}
