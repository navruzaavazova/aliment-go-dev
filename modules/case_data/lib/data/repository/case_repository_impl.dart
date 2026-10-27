import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/data/data_source/cases_remote_data_source.dart';
import 'package:case_data/data/dto/case_rename_request.dart';
import 'package:case_data/data/dto/case_status_request.dart';
import 'package:case_data/data/mapper/case_conflict_mapper.dart';
import 'package:case_data/data/mapper/case_mapper.dart';
import 'package:case_data/data/mapper/case_summary_mapper.dart';
import 'package:case_data/data/mapper/field_validation_mapper.dart';
import 'package:case_data/data/storage/case_list_cache.dart';
import 'package:case_data/domain/entities/case.dart';
import 'package:case_data/domain/entities/case_patch.dart';
import 'package:case_data/domain/entities/case_summary.dart';
import 'package:case_data/domain/entities/facts_patch.dart';
import 'package:case_data/domain/failures/case_not_found_failure.dart';
import 'package:case_data/domain/failures/submission_gone_failure.dart';
import 'package:case_data/domain/repository_interfaces/case_repository.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:network/network.dart';

/// Репозиторий дела: DTO → домен. Ошибки приходят из `NetworkErrorHandler`
/// готовыми `AppFailure` и пробрасываются как есть — своей иерархии у дела
/// нет, коды разбирает тот, кто вызывает (D42). Исключения — `404` у
/// [getCase] и [addSubmission]: `CaseNotFoundFailure`, как
/// `TurnNotFoundFailure` у хода; `404` у [updateSubmission]
/// и [deleteSubmission]: `SubmissionGoneFailure` (D63); `422 validation_error`
/// у [patchFacts], [addSubmission] и [updateSubmission]:
/// `FieldValidationFailure` (D61, D62). `409 case_archived` у всех записей
/// дела — `CaseArchivedFailure` (AG-0031).
class CaseRepositoryImpl implements CaseRepository {
  const CaseRepositoryImpl({
    required this._remoteDataSource,
    required this._cache,
  });

  final CasesRemoteDataSource _remoteDataSource;
  final CaseListCache _cache;

  static const _notFound = 404;

  @override
  Future<List<CaseSummary>> listCases() async {
    final response = await _remoteDataSource.listCases();
    await _cache.write(response);

    return [for (final item in response) item.toEntity()];
  }

  @override
  Future<List<CaseSummary>?> cachedCases() async {
    final cached = await _cache.read();
    if (cached == null) return null;

    return [for (final item in cached) item.toEntity()];
  }

  @override
  Future<CaseSummary?> cachedSummary(String caseId) async {
    final cached = await cachedCases();

    return cached?.where((item) => item.id == caseId).firstOrNull;
  }

  @override
  Future<Case> createCase(
    FactsPatch facts, {
    required String idempotencyKey,
  }) async {
    final response = await _remoteDataSource.createCase(
      facts.value,
      idempotencyKey: idempotencyKey,
    );

    return response.toEntity();
  }

  @override
  Future<Case> patchFacts({
    required String caseId,
    required FactsPatch patch,
  }) async {
    try {
      final response = await _remoteDataSource.patchFacts(
        caseId: caseId,
        patch: patch.value,
      );

      return response.toEntity();
    } on ServerFailure<ServerError> catch (failure) {
      throw failure.toCaseConflict() ??
          failure.toFieldValidationFailure() ??
          failure;
    }
  }

  @override
  Future<Case> getCase({required String caseId}) async {
    try {
      final response = await _remoteDataSource.getCase(caseId: caseId);

      return response.toEntity();
    } on ServerFailure<ServerError> catch (failure) {
      if (failure.statusCode == _notFound) {
        throw CaseNotFoundFailure(message: failure.model.message);
      }

      rethrow;
    }
  }

  @override
  Future<Case> addSubmission({
    required String caseId,
    required Submission submission,
  }) async {
    try {
      final response = await _remoteDataSource.addSubmission(
        caseId: caseId,
        submission: submission.toJson(),
      );

      return response.toEntity();
    } on ServerFailure<ServerError> catch (failure) {
      if (failure.statusCode == _notFound) {
        throw CaseNotFoundFailure(message: failure.model.message);
      }

      throw failure.toCaseConflict() ??
          failure.toFieldValidationFailure() ??
          failure;
    }
  }

  @override
  Future<Case> updateSubmission({
    required String caseId,
    required String submissionId,
    required Submission submission,
  }) async {
    try {
      final response = await _remoteDataSource.updateSubmission(
        caseId: caseId,
        submissionId: submissionId,
        submission: submission.toJson(),
      );

      return response.toEntity();
    } on ServerFailure<ServerError> catch (failure) {
      if (failure.statusCode == _notFound) {
        throw SubmissionGoneFailure(message: failure.model.message);
      }

      throw failure.toCaseConflict() ??
          failure.toFieldValidationFailure() ??
          failure;
    }
  }

  @override
  Future<Case> deleteSubmission({
    required String caseId,
    required String submissionId,
  }) async {
    try {
      final response = await _remoteDataSource.deleteSubmission(
        caseId: caseId,
        submissionId: submissionId,
      );

      return response.toEntity();
    } on ServerFailure<ServerError> catch (failure) {
      if (failure.statusCode == _notFound) {
        throw SubmissionGoneFailure(message: failure.model.message);
      }

      throw failure.toCaseConflict() ?? failure;
    }
  }

  @override
  Future<Case> updateCase({
    required String caseId,
    required CasePatch patch,
  }) async {
    try {
      final response = await _remoteDataSource.updateCase(
        caseId: caseId,
        patch: switch (patch) {
          CaseRename(:final customTitle) => CaseRenameRequest(
            customTitle: customTitle,
          ).toJson(),
          CaseArchive(:final isArchived) => CaseStatusRequest(
            status: isArchived
                ? CaseStatusRequest.archived
                : CaseStatusRequest.active,
          ).toJson(),
        },
      );

      return response.toEntity();
    } on ServerFailure<ServerError> catch (failure) {
      if (failure.statusCode == _notFound) {
        throw CaseNotFoundFailure(message: failure.model.message);
      }

      throw failure.toCaseConflict() ?? failure;
    }
  }

  /// Дела уже нет — тоже успех: удаление ушло с тоста или из фона,
  /// и повтор не должен возвращать карточку с ошибкой.
  @override
  Future<void> deleteCase({required String caseId}) async {
    try {
      await _remoteDataSource.deleteCase(caseId: caseId);
    } on NetworkFailure catch (failure) {
      if (failure.statusCode != _notFound) rethrow;
    }
    await _cache.remove(caseId);
  }
}
