import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/domain/entities/question_answer.dart';

/// `AnswerValue` контракта → домен — ввод хода (`Turn.input`) и уточнения
/// журнала дела S10 (D72). Форма, которой клиент не отправляет (число, дата,
/// `Period`), — `null`.
///
/// `{status, period: null}` у `year_period` и `month_period` одинаков —
/// разбирается как [FollowUpAnswerValue]: в JSON он тот же.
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

/// Объект ответа (D66, D74): `FollowUpAnswer` — `status` и ровно один ключ
/// `period`, `date` или `text`; `MultiFollowUpAnswer` — `values` и `text`;
/// `fields` — строки и `null`, без ключей [_reservedKeys]. `Period` клиент
/// не отправляет — не поднимается.
AnswerValue? _objectAnswerValue(Map<String, Object?> map) {
  if (map.length == 2 && map.containsKey('values') && map.containsKey('text')) {
    return _multiFollowUp(map['values'], map['text']);
  }

  if (map.length == 2 && map.containsKey('status')) {
    final status = map['status'];
    if (status is! String) return null;

    return switch (map) {
      {'period': final period} => _periodFollowUp(status, period),
      {'date': final date} => _dateFollowUp(status, date),
      {'text': final String? text} => TextFollowUpAnswerValue(
        status: status,
        text: text,
      ),
      _ => null,
    };
  }

  if (map.isEmpty ||
      map.keys.any(_reservedKeys.contains) ||
      !map.values.every((v) => v == null || v is String)) {
    return null;
  }

  return FieldsAnswerValue(Map.unmodifiable(map.cast<String, String?>()));
}

/// `{status, period}`: `YearPeriod` (`to_year` `null` — «по сегодня», D67)
/// или `MonthPeriod` (D74).
AnswerValue? _periodFollowUp(String status, Object? period) {
  if (period == null) return FollowUpAnswerValue(status: status);
  if (period is! Map<String, Object?>) return null;

  if (period['from_year'] is int && period['to_year'] is int?) {
    return FollowUpAnswerValue(
      status: status,
      period: YearPeriod.fromJson(period),
    );
  }

  if (period['from_month'] is String && period['to_month'] is String?) {
    try {
      return MonthFollowUpAnswerValue(
        status: status,
        period: MonthPeriod.fromJson(period),
      );
    } on FormatException {
      return null;
    }
  }

  return null;
}

/// `{status, date}`: дата `ГГГГ-ММ-ДД` или `null`; нечитаемая — не по схеме.
AnswerValue? _dateFollowUp(String status, Object? date) => switch (date) {
  null => DateFollowUpAnswerValue(status: status),
  final String date when DateTime.tryParse(date) != null =>
    DateFollowUpAnswerValue(status: status, date: DateTime.parse(date)),
  _ => null,
};

/// `MultiFollowUpAnswer`: `values` — строки, `text` — строка или `null`.
AnswerValue? _multiFollowUp(Object? values, Object? text) {
  if (values is! List<Object?> ||
      !values.every((v) => v is String) ||
      text is! String?) {
    return null;
  }

  return MultiFollowUpAnswerValue(
    values: List.unmodifiable(values.cast<String>()),
    text: text,
  );
}
