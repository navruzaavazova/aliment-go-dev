import 'package:alimony_core/json/date_only_json.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'period.g.dart';

/// Период «с — по» (`Period` контракта): период долга на S4.4, неустойки.
///
/// [to] `null` — «по сегодня»: конец периода сдвигается вместе с датой,
/// поэтому в данных его нет (⏳ Q55, К13).
@JsonSerializable(fieldRename: FieldRename.snake)
class Period extends Equatable {
  const Period({required this.from, this.to});

  factory Period.fromJson(Map<String, dynamic> json) => _$PeriodFromJson(json);

  @DateOnlyJson()
  final DateTime from;

  @DateOnlyNullableJson()
  final DateTime? to;

  Map<String, dynamic> toJson() => _$PeriodToJson(this);

  @override
  List<Object?> get props => [from, to];
}
