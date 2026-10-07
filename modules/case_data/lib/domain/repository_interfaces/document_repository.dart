import 'dart:typed_data';

import 'package:case_data/domain/entities/facts_patch.dart';
import 'package:case_data/domain/entities/rendered_document.dart';

/// Документы дела на сервере: рендер из `facts` и шаблона, без модели (D6, D56).
///
/// Ошибки — `AppFailure`: `TemplateUnavailableFailure` (`409`),
/// `TemplateNotFoundFailure` и `CaseNotFoundFailure` (`404`),
/// `FieldValidationFailure` (`422` с путями полей, D61), `MapFailure`
/// на ответ без ссылки; прочее — как пришло из сети (D42). 401 разбирают
/// `AuthInterceptor` и `SessionExpiredHandler`.
abstract interface class DocumentRepository {
  /// `POST /api/v1/cases/{case_id}/documents/{template_id}` — собранный
  /// документ со ссылкой или поля дозаполнения.
  ///
  /// [transientFacts] — реквизиты взыскателя только для этого рендера
  /// (D61): в `facts` не сохраняются, пустой патч — запрос без тела.
  Future<RenderedDocument> render({
    required String caseId,
    required String templateId,
    FactsPatch transientFacts = const FactsPatch.empty(),
  });

  /// `GET /api/v1/documents/{document_id}/file` — новая ссылка, когда
  /// ссылка из [render] протухла (D61). `409 document_not_ready` —
  /// `DocumentNotReadyFailure`, `404` — `DocumentNotFoundFailure`.
  Future<FileLink> fileLink(String documentId);

  /// Байты файла по ссылке [file] из [render] — сразу, ссылка не хранится.
  /// Ссылка на внешний хост, токен туда не уходит (D56). Ошибки — сетевые
  /// `AppFailure` как есть, включая `403` протухшей подписи.
  Future<Uint8List> download(FileLink file);
}
