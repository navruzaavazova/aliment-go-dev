import 'package:core_contracts/core_contracts.dart';

/// Дела нет — `404 case_not_found`: удалено с другого устройства. Повторять
/// нечего: S8 показывает ошибку только с выходом к делам (AG-0015).
class CaseNotFoundFailure extends AppFailure {
  const CaseNotFoundFailure({super.message = 'Case not found'});

  @override
  List<Object?> get props => [message];
}
