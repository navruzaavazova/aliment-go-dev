import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/data/plan_urls.dart';
import 'package:network/network.dart';

/// Remote-вызовы плана. Ошибки — `AppFailure` из `NetworkErrorHandler`
/// (D42).
abstract interface class PlanRemoteDataSource {
  /// `GET` [PlanUrls.plan] — последняя версия плана дела.
  Future<Plan> getPlan({required String caseId});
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
}
