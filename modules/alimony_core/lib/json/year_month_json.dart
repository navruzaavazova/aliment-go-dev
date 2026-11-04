import 'package:alimony_core/models/year_month.dart';
import 'package:json_annotation/json_annotation.dart';

/// [YearMonth] ↔ `ГГГГ-ММ`. Нечитаемое значение — исключение: контракт
/// требует `from_month`, а период без начала смысла не имеет.
class YearMonthJson implements JsonConverter<YearMonth, String> {
  const YearMonthJson();

  @override
  YearMonth fromJson(String json) => parse(json);

  /// Месяц контракта; не `ГГГГ-ММ` — [FormatException].
  static YearMonth parse(String json) =>
      YearMonth.tryParse(json) ??
      (throw FormatException('Ожидался месяц ГГГГ-ММ', json));

  @override
  String toJson(YearMonth object) => object.toWire();
}

/// То же, что [YearMonthJson], для `to_month`: `null` — «по сегодня».
///
/// Нечитаемое значение — исключение, а не `null`: иначе закрытый период
/// молча стал бы открытым «по сегодня» (ревью AG-0036), как и у `YearPeriod`.
class YearMonthNullableJson implements JsonConverter<YearMonth?, String?> {
  const YearMonthNullableJson();

  @override
  YearMonth? fromJson(String? json) =>
      json == null ? null : YearMonthJson.parse(json);

  @override
  String? toJson(YearMonth? object) => object?.toWire();
}
