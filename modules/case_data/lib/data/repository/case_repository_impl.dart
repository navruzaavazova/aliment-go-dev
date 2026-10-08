import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/data/data_source/cases_remote_data_source.dart';
import 'package:case_data/data/mapper/case_mapper.dart';
import 'package:case_data/data/mapper/field_validation_mapper.dart';
import 'package:case_data/domain/entities/case.dart';
import 'package:case_data/domain/entities/facts_patch.dart';
import 'package:case_data/domain/failures/case_not_found_failure.dart';
import 'package:case_data/domain/repository_interfaces/case_repository.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:network/network.dart';

/// Репозиторий дела: DTO → домен. Ошибки приходят из `NetworkErrorHandler`
/// готовыми `AppFailure` и пробрасываются как есть — своей иерархии у дела
/// нет, коды разбирает тот, кто вызывает (D42). Исключения — `404` у
/// [getCase] и [addSubmission]: `CaseNotFoundFailure`, как
/// `TurnNotFoundFailure` у хода; `422 validation_error` у [patchFacts]
/// и [addSubmission]: `FieldValidationFailure` (D61, D62).
class CaseRepositoryImpl implements CaseRepository {
  const CaseRepositoryImpl({required this._remoteDataSource});

  final CasesRemoteDataSource _remoteDataSource;

  static const _notFound = 404;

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
      throw failure.toFieldValidationFailure() ?? failure;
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

      throw failure.toFieldValidationFailure() ?? failure;
    }
  }
}
