import 'package:equatable/equatable.dart';

/// Итог хода (`Turn.result` контракта) — есть только у законченного хода
/// со статусом `need_info`, `ready` или `stop`.
///
/// Симметрично `TurnInput`: разобраны варианты, которые клиент этой версии
/// умеет показать, остальное — [UnsupportedTurnResult].
sealed class TurnResult extends Equatable {
  const TurnResult();
}

/// Модель просит уточнений — раунд вопросов S7.
class NeedInfoTurnResult extends TurnResult {
  const NeedInfoTurnResult({
    required this.round,
    required this.questionIds,
    required this.reason,
  });

  /// Номер раунда, 1–3.
  final int round;

  /// Id вопросов банка в порядке модели; текст и варианты —
  /// `GET /question-bank`.
  final List<String> questionIds;

  /// Зачем модели уточнения — свободный текст модели, ПДн в нём нет.
  final String reason;

  @override
  List<Object?> get props => [round, questionIds, reason];
}

/// Итог, который клиент этой версии не показывает: план (`ready`) и стоп —
/// до задачи S8, — незнакомый или битый вариант от бэкенда. Экран ведёт
/// к делу, а не падает.
// TODO(Javoh): `ready` и `stop` — вместе с экраном плана S8.
class UnsupportedTurnResult extends TurnResult {
  const UnsupportedTurnResult();

  @override
  List<Object?> get props => [];
}
