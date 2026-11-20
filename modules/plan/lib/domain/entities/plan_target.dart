import 'package:equatable/equatable.dart';

/// Что открывает S8: план хода ([PlanTarget.new]) или прежнюю версию плана
/// ([PlanTarget.version]) — S8 в архиве с S10 (D72).
sealed class PlanTarget extends Equatable {
  const factory PlanTarget({required String caseId, required String turnId}) =
      PlanTurnTarget;

  /// [currentTurnId] — ход текущей версии плана для плашки с «Открыть»
  /// и «К текущему плану»; `null` — её нет в журнале S10.
  const factory PlanTarget.version({
    required String caseId,
    required int version,
    String? currentTurnId,
  }) = PlanVersionTarget;

  const PlanTarget._({required this.caseId});

  final String caseId;
}

/// Ход `ready` или `stop`.
final class PlanTurnTarget extends PlanTarget {
  const PlanTurnTarget({required super.caseId, required this.turnId})
    : super._();

  final String turnId;

  @override
  List<Object?> get props => [caseId, turnId];
}

/// Прежняя версия плана — только чтение.
final class PlanVersionTarget extends PlanTarget {
  const PlanVersionTarget({
    required super.caseId,
    required this.version,
    this.currentTurnId,
  }) : super._();

  final int version;
  final String? currentTurnId;

  @override
  List<Object?> get props => [caseId, version, currentTurnId];
}
