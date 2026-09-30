import 'dart:typed_data';

import 'package:case_data/domain/entities/rendered_document.dart';

/// Документы дела на сервере: рендер из `facts` и шаблона, без модели (D6, D56).
///
/// Ошибки — `AppFailure`: `TemplateUnavailableFailure` (`409`),
/// `TemplateNotFoundFailure` и `CaseNotFoundFailure` (`404`), `MapFailure`
/// на ответ без ссылки; прочее — как пришло из сети (D42). 401 разбирают
/// `AuthInterceptor` и `SessionExpiredHandler`.
abstract interface class DocumentRepository {
  /// `POST /api/v1/cases/{case_id}/documents/{template_id}` — собранный
  /// документ со ссылкой или список недостающих полей.
  Future<RenderedDocument> render({
    required String caseId,
    required String templateId,
  });

  /// Байты файла по ссылке [file] из [render] — сразу, ссылка не хранится.
  /// Ссылка на внешний хост, токен туда не уходит (D56). Ошибки — сетевые
  /// `AppFailure` как есть, включая `403` протухшей подписи.
  Future<Uint8List> download(FileLink file);
}
