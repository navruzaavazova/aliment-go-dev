import 'package:core_contracts/core_contracts.dart';

/// Плана нет — `404 plan_not_found`: дело-черновик или последний ход
/// закончился `stop` (D68). Не ошибка экрана: S3 показывает дело без плана.
class PlanNotFoundFailure extends AppFailure {
  const PlanNotFoundFailure({super.message = 'Plan not found'});

  @override
  List<Object?> get props => [message];
}
