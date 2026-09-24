import 'package:equatable/equatable.dart';

/// Ход, за которым следит экран: дело и ход в нём. S6 открывается по этой
/// паре — после `202` с S5, после `409 turn_in_progress` и, когда появится
/// фича дел, по `CaseSummary.active_turn_id`.
class TurnTarget extends Equatable {
  const TurnTarget({required this.caseId, required this.turnId});

  final String caseId;
  final String turnId;

  /// Тот же дело, другой ход — после «Повторить» и «Повторить сейчас».
  TurnTarget withTurn(String turnId) =>
      TurnTarget(caseId: caseId, turnId: turnId);

  @override
  List<Object?> get props => [caseId, turnId];
}
