import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';

/// Ход текущего плана — для строки «Подготовлены документы (N шт.)»
/// (AG-0046, D80), когда версии плана в загруженных страницах журнала нет.
/// Сбой (`404` — плана нет, сеть, `5xx`) — `AppFailure`: нажатие без
/// реакции.
class LoadCurrentPlanTurnUseCase extends UseCase<String, String> {
  const LoadCurrentPlanTurnUseCase({required this._planRepository});

  final PlanRepository _planRepository;

  /// [params] — `case_id`.
  @override
  Future<String> makeRequest(String params) async =>
      (await _planRepository.getPlan(caseId: params)).turnId;
}
