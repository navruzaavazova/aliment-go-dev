import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/domain/entities/question_answer.dart';

/// `AnswerValue` контракта → домен — ввод хода (`Turn.input`) и уточнения
/// журнала дела S10 (D72). Форма, которой клиент не отправляет (число, дата,
/// `Period`), — `null`.
AnswerValue? answerValueFromJson(Object? value) => switch (value) {
  null => const NullAnswerValue(),
  final String value => StringAnswerValue(value),
  final List<Object?> values when values.every((v) => v is String) =>
    StringListAnswerValue(List.unmodifiable(values.cast<String>())),
  final Map<String, Object?> map => _objectAnswerValue(map),
  _ => null,
};

/// Ключи, которых нет у ответа `fields`: они у `FollowUpAnswer` и `Period`
/// (контракт, `AnswerValue.oneOf`, D66).
const _reservedKeys = {'status', 'period', 'from', 'to'};

/// Объект ответа (D66): `FollowUpAnswer` — ровно ключи `status` и `period`;
/// `fields` — строки и `null`, без ключей [_reservedKeys]. `Period` клиент
/// не отправляет — не поднимается.
AnswerValue? _objectAnswerValue(Map<String, Object?> map) {
  if (map.length == 2 &&
      map.containsKey('status') &&
      map.containsKey('period')) {
    final status = map['status'];
    final period = map['period'];
    if (status is! String) return null;
    if (period == null) return FollowUpAnswerValue(status: status);
    // `to_year` `null` — «по сегодня» (D67).
    if (period is! Map<String, Object?> ||
        period['from_year'] is! int ||
        period['to_year'] is! int?) {
      return null;
    }

    return FollowUpAnswerValue(
      status: status,
      period: YearPeriod.fromJson(period),
    );
  }

  if (map.isEmpty ||
      map.keys.any(_reservedKeys.contains) ||
      !map.values.every((v) => v == null || v is String)) {
    return null;
  }

  return FieldsAnswerValue(Map.unmodifiable(map.cast<String, String?>()));
}
