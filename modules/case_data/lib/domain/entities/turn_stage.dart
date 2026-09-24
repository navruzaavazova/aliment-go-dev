import 'package:json_annotation/json_annotation.dart';

/// Этап хода на бэкенде (`Turn.stage`) — только при `processing`.
///
/// S6 его пока не показывает: подписей стадий нет (⏳ Q33). Поле парсится,
/// чтобы не терять его при приходе текстов, и чтобы новый этап от бэкенда
/// не ломал разбор.
enum TurnStage {
  /// Ход принят бэкендом.
  @JsonValue('received')
  received,

  /// Ждём ответ модели.
  @JsonValue('analyzing')
  analyzing,

  /// Ответ модели проверяет валидатор.
  @JsonValue('validating')
  validating,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown,
}
