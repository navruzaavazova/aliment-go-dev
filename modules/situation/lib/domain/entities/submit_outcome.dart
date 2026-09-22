import 'package:equatable/equatable.dart';

/// Чем кончилось «Разобрать ситуацию». Сеть и прочие сбои — не исход,
/// а `Result.failure`.
sealed class SubmitOutcome extends Equatable {
  const SubmitOutcome();

  @override
  List<Object?> get props => [];
}

/// Сессии нет — стена аккаунта. Запроса не было, черновик сохранён.
final class SubmitNeedsAccount extends SubmitOutcome {
  const SubmitNeedsAccount();
}

/// Ход принят (`202`), черновик дела стёрт. [caseId] — дело хода: S5
/// после анкеты могла создать его только что (D51).
final class SubmitAccepted extends SubmitOutcome {
  const SubmitAccepted({required this.caseId, required this.turnId});

  final String caseId;
  final String turnId;

  @override
  List<Object?> get props => [caseId, turnId];
}

/// У дела уже идёт ход (`409 turn_in_progress`) — новый не запущен,
/// черновик на месте; дальше — поллинг хода [turnId].
final class SubmitTurnInProgress extends SubmitOutcome {
  const SubmitTurnInProgress({required this.caseId, required this.turnId});

  final String caseId;
  final String turnId;

  @override
  List<Object?> get props => [caseId, turnId];
}
