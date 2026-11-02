import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/data/data_source/plan_remote_data_source.dart';
import 'package:case_data/domain/failures/case_not_found_failure.dart';
import 'package:case_data/domain/failures/plan_not_found_failure.dart';
import 'package:case_data/domain/repository_interfaces/plan_repository.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:network/network.dart';

/// Репозиторий плана. Оба `404` различаются по `detail.code`: без плана
/// S3 рисует дело, без дела — «Дело не найдено». `404` с незнакомым кодом —
/// как без дела: показывать нечего.
class PlanRepositoryImpl implements PlanRepository {
  const PlanRepositoryImpl({required this._remoteDataSource});

  final PlanRemoteDataSource _remoteDataSource;

  static const _notFound = 404;
  static const _planNotFound = 'plan_not_found';

  @override
  Future<Plan> getPlan({required String caseId}) =>
      _notFoundMapped(() => _remoteDataSource.getPlan(caseId: caseId));

  /// Версия плана для S8 в архиве (D72): нет версии — `plan_not_found`.
  @override
  Future<Plan> getPlanVersion({required String caseId, required int version}) =>
      _notFoundMapped(
        () =>
            _remoteDataSource.getPlanVersion(caseId: caseId, version: version),
      );

  Future<Plan> _notFoundMapped(Future<Plan> Function() request) async {
    try {
      return await request();
    } on ServerFailure<ServerError> catch (failure) {
      if (failure.statusCode != _notFound) rethrow;

      final ServerError(:code, :message) = failure.model;

      throw code == _planNotFound
          ? PlanNotFoundFailure(message: message)
          : CaseNotFoundFailure(message: message);
    }
  }
}
