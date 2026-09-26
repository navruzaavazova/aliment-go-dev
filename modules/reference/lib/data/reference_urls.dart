/// Эндпоинты справочников. Контракт — `docs/api/openapi.yaml`, тег `reference`.
///
/// Код — по `getQuestionBank` (AG-0014) и `getCatalog` (AG-0015).
abstract final class ReferenceUrls {
  static const questionBank = '/api/v1/question-bank';
  static const catalog = '/api/v1/catalog';
}
