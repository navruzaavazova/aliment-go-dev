import 'package:alimony_core/json/year_month_json.dart';
import 'package:alimony_core/models/year_month.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'month_period.g.dart';

/// Период «месяц и год» (`MonthPeriod` контракта) — раскрытие `month_period`
/// на S7 блока «Неустойка» (D74).
///
/// Ключи JSON — `from_month` / `to_month`, не `from` / `to` и не
/// `from_year` / `to_year`: иначе форма совпала бы с `Period` или
/// `YearPeriod` (урок D66).
@JsonSerializable(fieldRename: FieldRename.snake)
class MonthPeriod extends Equatable {
  const MonthPeriod({required this.fromMonth, this.toMonth});

  factory MonthPeriod.fromJson(Map<String, dynamic> json) =>
      _$MonthPeriodFromJson(json);

  @YearMonthJson()
  final YearMonth fromMonth;

  /// Последний месяц; `null` — по сегодня. Ключ в JSON есть всегда: контракт
  /// требует `to_month`.
  @YearMonthNullableJson()
  final YearMonth? toMonth;

  bool get isToToday => toMonth == null;

  Map<String, dynamic> toJson() => _$MonthPeriodToJson(this);

  @override
  List<Object?> get props => [fromMonth, toMonth];
}
