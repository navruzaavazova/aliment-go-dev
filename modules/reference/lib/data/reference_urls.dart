/// Эндпоинты справочников. Контракт — `docs/api/openapi.yaml`, тег `reference`.
///
/// Код — по `getQuestionBank` (AG-0014), `getCatalog` (AG-0015)
/// и `getGuideFile` (AG-0047).
abstract final class ReferenceUrls {
  static const questionBank = '/api/v1/question-bank';
  static const catalog = '/api/v1/catalog';

  /// Справочный PDF клиента — `admin_claim` (D83).
  static String guide(String guideId) =>
      '/api/v1/guides/${Uri.encodeComponent(guideId)}';
}
