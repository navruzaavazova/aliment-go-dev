import 'package:equatable/equatable.dart';

/// Ход, итог которого показывает S8: дело и ход в нём. План и стоп экран
/// перечитывает с сервера, а не берёт из аргументов роута (как S7, D53).
class PlanTarget extends Equatable {
  const PlanTarget({required this.caseId, required this.turnId});

  final String caseId;
  final String turnId;

  @override
  List<Object?> get props => [caseId, turnId];
}
