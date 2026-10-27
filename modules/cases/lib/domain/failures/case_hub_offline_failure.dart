import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';

/// S3 без сети (Д-104): дело не пришло, но в кэше списка есть его сводка —
/// шапка «название · должник» рисуется из неё. Дела целиком на устройстве
/// нет: под шапкой — «Нет связи».
class CaseHubOfflineFailure extends AppFailure {
  const CaseHubOfflineFailure({this.cached, super.message = 'No connection'});

  /// Сводка дела из кэша списка; `null` — его там нет.
  final CaseSummary? cached;

  @override
  List<Object?> get props => [message, cached];
}
