import 'package:json_annotation/json_annotation.dart';

/// `DateTime` ↔ `yyyy-MM-dd` — JSON Schema `format: date`
/// (`contract/facts.schema.json`, поля `birth_date`, `issued_at`, `submitted_at`).
///
/// `toIso8601String()` не годится: он пишет дату со временем
/// (`2018-05-01T00:00:00.000`), а контракт ждёт одну дату.
class DateOnlyJson implements JsonConverter<DateTime, String> {
  const DateOnlyJson();

  @override
  DateTime fromJson(String json) => DateTime.parse(json);

  @override
  String toJson(DateTime object) => formatDate(object);

  /// Дата в формате контракта. Локальное представление — дело слоя рендера
  /// и виджетов, в данных дата всегда ISO 8601 (CLAUDE.md, «Модели»).
  static String formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }
}

/// То же, что [DateOnlyJson], для необязательных полей: `null` — «не знаю» (D44),
/// нечитаемая дата — тоже `null`, а не исключение.
class DateOnlyNullableJson implements JsonConverter<DateTime?, String?> {
  const DateOnlyNullableJson();

  @override
  DateTime? fromJson(String? json) =>
      json == null ? null : DateTime.tryParse(json);

  @override
  String? toJson(DateTime? object) =>
      object == null ? null : DateOnlyJson.formatDate(object);
}
