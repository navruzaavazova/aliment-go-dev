import 'package:case_data/data/case_urls.dart';
import 'package:case_data/data/dto/case_response.dart';
import 'package:case_data/data/dto/case_summary_response.dart';
import 'package:case_data/data/idempotency.dart';
import 'package:network/network.dart';

/// Remote-вызовы дела. Ошибки — `AppFailure` из `NetworkErrorHandler`:
/// ответ с `detail.code` — `ServerFailure<ServerError>` при любом статусе,
/// кроме 401 (D42).
abstract interface class CasesRemoteDataSource {
  /// `GET` [CaseUrls.cases] — карточки дел без `facts` (D68).
  Future<List<CaseSummaryResponse>> listCases();

  /// `POST` [CaseUrls.cases] с первыми фактами дела и `Idempotency-Key`.
  Future<CaseResponse> createCase(
    Map<String, Object?> facts, {
    required String idempotencyKey,
  });

  /// `PATCH` [CaseUrls.facts] — JSON Merge Patch по фактам (RFC 7396).
  Future<CaseResponse> patchFacts({
    required String caseId,
    required Map<String, Object?> patch,
  });

  /// `GET` [CaseUrls.caseById] — дело целиком.
  Future<CaseResponse> getCase({required String caseId});

  /// `PATCH` [CaseUrls.caseById] — merge-patch по полям дела, не по фактам
  /// (AG-0031); ответ — дело целиком.
  Future<CaseResponse> updateCase({
    required String caseId,
    required Map<String, Object?> patch,
  });

  /// `DELETE` [CaseUrls.caseById] — `204`, тела нет (AG-0031).
  Future<void> deleteCase({required String caseId});

  /// `POST` [CaseUrls.submissions] — одна подача в конец `facts.submissions`;
  /// ответ `201` — дело целиком.
  Future<CaseResponse> addSubmission({
    required String caseId,
    required Map<String, Object?> submission,
  });

  /// `PUT` [CaseUrls.submission] — подача целиком; ответ `200` — дело.
  Future<CaseResponse> updateSubmission({
    required String caseId,
    required String submissionId,
    required Map<String, Object?> submission,
  });

  /// `DELETE` [CaseUrls.submission]; ответ `200` — дело без подачи.
  Future<CaseResponse> deleteSubmission({
    required String caseId,
    required String submissionId,
  });
}

class CasesRemoteDataSourceImpl implements CasesRemoteDataSource {
  const CasesRemoteDataSourceImpl({required this._restClient});

  final RestClientService _restClient;

  static const _case = ObjectParser(CaseResponse.fromJson);
  static const _cases = ListParser(
    CaseSummaryResponse.fromJson,
    forKey: 'items',
  );

  /// Тип тела патча по RFC 7396 — его ждёт контракт
  /// (`requestBody.content: application/merge-patch+json`).
  static final _mergePatch = Options(
    contentType: 'application/merge-patch+json',
  );

  @override
  Future<List<CaseSummaryResponse>> listCases() =>
      _restClient.get(CaseUrls.cases, parser: _cases);

  @override
  Future<CaseResponse> createCase(
    Map<String, Object?> facts, {
    required String idempotencyKey,
  }) => _restClient.post(
    CaseUrls.cases,
    // Тело собирается здесь, а не DTO: факты приходят готовым JSON-объектом
    // от маппера анкеты — он единственный различает «не знаю» и «не заполнял».
    body: {'facts': facts},
    options: Options(headers: {idempotencyKeyHeader: idempotencyKey}),
    parser: _case,
  );

  @override
  Future<CaseResponse> patchFacts({
    required String caseId,
    required Map<String, Object?> patch,
  }) => _restClient.patch(
    CaseUrls.facts(caseId),
    body: patch,
    options: _mergePatch,
    parser: _case,
  );

  @override
  Future<CaseResponse> getCase({required String caseId}) =>
      _restClient.get(CaseUrls.caseById(caseId), parser: _case);

  @override
  Future<CaseResponse> addSubmission({
    required String caseId,
    required Map<String, Object?> submission,
  }) => _restClient.post(
    CaseUrls.submissions(caseId),
    body: submission,
    parser: _case,
  );

  @override
  Future<CaseResponse> updateSubmission({
    required String caseId,
    required String submissionId,
    required Map<String, Object?> submission,
  }) => _restClient.put(
    CaseUrls.submission(caseId, submissionId),
    body: submission,
    parser: _case,
  );

  @override
  Future<CaseResponse> deleteSubmission({
    required String caseId,
    required String submissionId,
  }) => _restClient.delete(
    CaseUrls.submission(caseId, submissionId),
    parser: _case,
  );

  @override
  Future<CaseResponse> updateCase({
    required String caseId,
    required Map<String, Object?> patch,
  }) => _restClient.patch(
    CaseUrls.caseById(caseId),
    body: patch,
    options: _mergePatch,
    parser: _case,
  );

  @override
  Future<void> deleteCase({required String caseId}) =>
      _restClient.delete<Object?>(CaseUrls.caseById(caseId));
}
