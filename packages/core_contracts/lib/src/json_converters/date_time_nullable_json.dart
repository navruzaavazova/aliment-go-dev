import 'package:json_annotation/json_annotation.dart';

/// `DateTime?` ↔ ISO-8601. Невалидная строка → `null`, а не исключение.
class DateTimeNullableJson implements JsonConverter<DateTime?, String?> {
  const DateTimeNullableJson();

  @override
  DateTime? fromJson(String? json) =>
      json == null ? null : DateTime.tryParse(json);

  @override
  String? toJson(DateTime? object) => object?.toIso8601String();
}
