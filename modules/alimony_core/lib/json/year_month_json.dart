import 'package:alimony_core/models/year_month.dart';
import 'package:json_annotation/json_annotation.dart';

/// [YearMonth] ↔ `ГГГГ-ММ`. Нечитаемое значение — исключение: контракт
/// требует `from_month`, а период без начала смысла не имеет.
class YearMonthJson implements JsonConverter<YearMonth, String> {
  const YearMonthJson();

  @override
  YearMonth fromJson(String json) =>
      YearMonth.tryParse(json) ??
      (throw FormatException('Ожидался месяц ГГГГ-ММ', json));

  @override
  String toJson(YearMonth object) => object.toWire();
}

/// То же, что [YearMonthJson], для `to_month`: `null` — «по сегодня»,
/// нечитаемое значение — тоже `null`.
class YearMonthNullableJson implements JsonConverter<YearMonth?, String?> {
  const YearMonthNullableJson();

  @override
  YearMonth? fromJson(String? json) =>
      json == null ? null : YearMonth.tryParse(json);

  @override
  String? toJson(YearMonth? object) => object?.toWire();
}
