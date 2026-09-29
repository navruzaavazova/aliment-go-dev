/// Эндпоинты документов. Контракт — `docs/api/openapi.yaml`, тег `documents`.
///
/// В `x-status: proposed` — рендер документа (AG-0017). `getDocumentFile`
/// тоже `proposed`, но кода по нему нет: ссылку отдаёт рендер (D56).
abstract final class DocumentUrls {
  static String render(String caseId, String templateId) =>
      '/api/v1/cases/$caseId/documents/$templateId';
}
