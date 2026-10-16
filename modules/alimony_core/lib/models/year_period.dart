import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'year_period.g.dart';

/// Период годами «2022–2024» (`YearPeriod` контракта): раскрытие вопросов
/// о больничных и вычетах на S7 (ответ клиента 7, D66).
///
/// Один год — [fromYear] = [toYear]; «по сегодня» — [toYear] `null`
/// (ответ клиента 3.5, D67).
@JsonSerializable(fieldRename: FieldRename.snake)
class YearPeriod extends Equatable {
  const YearPeriod({required this.fromYear, this.toYear});

  factory YearPeriod.fromJson(Map<String, dynamic> json) =>
      _$YearPeriodFromJson(json);

  final int fromYear;

  /// Последний год; `null` — по сегодня. Ключ в JSON есть всегда: контракт
  /// требует `to_year`.
  final int? toYear;

  bool get isToToday => toYear == null;

  Map<String, dynamic> toJson() => _$YearPeriodToJson(this);

  @override
  List<Object?> get props => [fromYear, toYear];
}
