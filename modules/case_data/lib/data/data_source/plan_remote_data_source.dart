import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/data/plan_urls.dart';
import 'package:network/network.dart';

/// Remote-вызовы плана. Ошибки — `AppFailure` из `NetworkErrorHandler`
/// (D42).
abstract interface class PlanRemoteDataSource {
  /// `GET` [PlanUrls.plan] — последняя версия плана дела.
  Future<Plan> getPlan({required String caseId});

  /// `GET` [PlanUrls.version] — версия плана [version] (D72).
  Future<Plan> getPlanVersion({required String caseId, required int version});
}

class PlanRemoteDataSourceImpl implements PlanRemoteDataSource {
  const PlanRemoteDataSourceImpl({required this._restClient});

  final RestClientService _restClient;

  /// Своего DTO нет: `Plan` — модель контракта из ядра, её `fromJson`
  /// генерирует json_serializable, как у плана в ответе хода.
  static const _plan = ObjectParser(Plan.fromJson);

  @override
  Future<Plan> getPlan({required String caseId}) =>
      _restClient.get(PlanUrls.plan(caseId), parser: _plan);

  @override
  Future<Plan> getPlanVersion({required String caseId, required int version}) =>
      _restClient.get(PlanUrls.version(caseId, version), parser: _plan);
}
