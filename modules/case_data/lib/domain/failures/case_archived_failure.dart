import 'package:core_contracts/core_contracts.dart';

/// Дело завершено — `409 case_archived` (AG-0031, Д-112): правка фактов,
/// подачи, своё название и новый ход не принимаются. Обычно — завершили
/// на другом устройстве: экран показывает тост, закрывает форму и перечитывает
/// дело, которое откроется только для чтения.
class CaseArchivedFailure extends AppFailure {
  const CaseArchivedFailure({super.message = 'Case archived'});

  @override
  List<Object?> get props => [message];
}
