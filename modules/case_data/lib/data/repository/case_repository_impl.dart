import 'package:case_data/data/data_source/cases_remote_data_source.dart';
import 'package:case_data/data/mapper/case_mapper.dart';
import 'package:case_data/domain/entities/case.dart';
import 'package:case_data/domain/entities/facts_patch.dart';
import 'package:case_data/domain/repository_interfaces/case_repository.dart';

/// Репозиторий дела: DTO → домен. Ошибки приходят из `NetworkErrorHandler`
/// готовыми `AppFailure` и пробрасываются как есть — своей иерархии у дела
/// нет, коды разбирает тот, кто вызывает (D42).
class CaseRepositoryImpl implements CaseRepository {
  const CaseRepositoryImpl({required this._remoteDataSource});

  final CasesRemoteDataSource _remoteDataSource;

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
    final response = await _remoteDataSource.patchFacts(
      caseId: caseId,
      patch: patch.value,
    );

    return response.toEntity();
  }
}
