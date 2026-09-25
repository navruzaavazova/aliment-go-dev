import 'package:case_data/domain/entities/turn_failure_code.dart';
import 'package:case_data/domain/entities/turn_input.dart';
import 'package:case_data/domain/entities/turn_result.dart';
import 'package:case_data/domain/entities/turn_stage.dart';
import 'package:case_data/domain/entities/turn_status.dart';
import 'package:equatable/equatable.dart';

/// Ход дела: один вызов модели на бэкенде (D11).
class Turn extends Equatable {
  const Turn({
    required this.id,
    required this.caseId,
    required this.status,
    required this.input,
    required this.createdAt,
    this.completedAt,
    this.stage,
    this.failureCode,
    this.result,
  });

  final String id;
  final String caseId;
  final TurnStatus status;

  /// С чем ход запущен — для повтора.
  final TurnInput input;

  /// Серверное время создания хода: от него считается порог «дольше
  /// обычного» на S6.
  final DateTime createdAt;

  /// Серверное время окончания хода: дата в подзаголовке S8-stop.
  /// У идущего хода — `null`.
  final DateTime? completedAt;

  /// Этап — только при [TurnStatus.processing]; на экран не выводится (⏳ Q33).
  final TurnStage? stage;

  /// Причина — только при [TurnStatus.failed] (⏳ Q34).
  final TurnFailureCode? failureCode;

  /// Итог — только при `need_info`, `ready` и `stop`; у идущего, упавшего
  /// и отменённого хода его нет.
  final TurnResult? result;

  /// Ход ещё идёт — клиент продолжает поллинг.
  bool get isProcessing => status == TurnStatus.processing;

  @override
  List<Object?> get props => [
    id,
    caseId,
    status,
    input,
    createdAt,
    completedAt,
    stage,
    failureCode,
    result,
  ];
}
