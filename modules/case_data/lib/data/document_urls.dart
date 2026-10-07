/// Эндпоинты документов. Контракт — `docs/api/openapi.yaml`, тег `documents`.
///
/// В `x-status: proposed` — рендер документа (AG-0017, AG-0021) и новая
/// ссылка на файл, когда ссылка из рендера протухла (AG-0021, D61).
abstract final class DocumentUrls {
  static String render(String caseId, String templateId) =>
      '/api/v1/cases/$caseId/documents/$templateId';

  static String file(String documentId) => '/api/v1/documents/$documentId/file';
}
