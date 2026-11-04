import 'package:alimony_core/alimony_core.dart';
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
    this.blockId,
  });

  /// Номер раунда, 1–3.
  final int round;

  /// Id вопросов банка в порядке модели; текст и варианты —
  /// `GET /question-bank`.
  final List<String> questionIds;

  /// Зачем модели уточнения — свободный текст модели, ПДн в нём нет.
  final String reason;

  /// Вопросы спецблока (D74): S7 в шапке пишет «{Блок} · вопросы», ответ —
  /// ход блока. `null` — обычный раунд.
  final String? blockId;

  @override
  List<Object?> get props => [round, questionIds, reason, blockId];
}

/// План готов — экран S8 (AG-0015).
class ReadyTurnResult extends TurnResult {
  const ReadyTurnResult(this.plan);

  final Plan plan;

  @override
  List<Object?> get props => [plan];
}

/// Модель остановила разбор — экран S8-stop.
///
/// `message` стопа — свободный текст модели вне разрешённых четырёх (D6):
/// на экран он не идёт, тексты статичные по [reason] (⏳ Q38), поэтому
/// не маппится.
class StopTurnResult extends TurnResult {
  const StopTurnResult(this.reason);

  final StopReason reason;

  @override
  List<Object?> get props => [reason];
}

/// Итог, который клиент этой версии не показывает: незнакомый или битый
/// вариант от бэкенда. Экран ведёт к делу, а не падает.
class UnsupportedTurnResult extends TurnResult {
  const UnsupportedTurnResult();

  @override
  List<Object?> get props => [];
}
