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

/// Ход принят (`202`), черновик дела стёрт.
final class SubmitAccepted extends SubmitOutcome {
  const SubmitAccepted(this.turnId);

  final String turnId;

  @override
  List<Object?> get props => [turnId];
}

/// У дела уже идёт ход (`409 turn_in_progress`) — новый не запущен,
/// черновик на месте; дальше — поллинг хода [turnId].
final class SubmitTurnInProgress extends SubmitOutcome {
  const SubmitTurnInProgress(this.turnId);

  final String turnId;

  @override
  List<Object?> get props => [turnId];
}
