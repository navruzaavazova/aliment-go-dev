import 'package:case_data/domain/entities/case_history_page.dart';
import 'package:case_data/domain/entities/prepared_documents_action.dart';

/// Журнал дела S10 (D72). Ошибки — `AppFailure`, как у `CaseRepository`.
abstract interface class CaseHistoryRepository {
  /// `GET /api/v1/cases/{case_id}/events` — страница событий, новые сверху;
  /// [cursor] — `nextCursor` прошлой страницы, `null` — первая.
  ///
  /// `404` — `CaseNotFoundFailure`.
  Future<CaseHistoryPage> getHistory({required String caseId, String? cursor});

  /// `POST /api/v1/cases/{case_id}/prepared-documents` — документы
  /// [templateIds] отданы пользователю (AG-0046, D80): бэкенд пишет событие
  /// `document_prepared`, повтор того же набора за [localDate] склеивает.
  /// Вызывать через `PreparedDocumentsReporter` — он не ждёт ответа.
  ///
  /// `404` — `CaseNotFoundFailure`.
  Future<void> markDocumentsPrepared({
    required String caseId,
    required List<String> templateIds,
    required PreparedDocumentsAction action,
    required DateTime localDate,
  });
}
