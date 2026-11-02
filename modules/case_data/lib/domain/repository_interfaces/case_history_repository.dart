import 'package:case_data/domain/entities/case_history_page.dart';

/// Журнал дела S10 (D72). Ошибки — `AppFailure`, как у `CaseRepository`.
abstract interface class CaseHistoryRepository {
  /// `GET /api/v1/cases/{case_id}/events` — страница событий, новые сверху;
  /// [cursor] — `nextCursor` прошлой страницы, `null` — первая.
  ///
  /// `404` — `CaseNotFoundFailure`.
  Future<CaseHistoryPage> getHistory({required String caseId, String? cursor});
}
