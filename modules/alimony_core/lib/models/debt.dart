import 'package:alimony_core/json/date_only_json.dart';
import 'package:alimony_core/models/enums/yes_no_unknown.dart';
import 'package:alimony_core/models/period.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'debt.g.dart';

/// Задолженность по алиментам (`Facts.debt`), шаг S4.4.
@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class Debt extends Equatable {
  const Debt({
    this.amount,
    this.approximate,
    this.period,
    this.hasCalcOrder,
    this.calcDate,
    this.calcRequested,
  });

  factory Debt.fromJson(Map<String, dynamic> json) => _$DebtFromJson(json);

  /// Сумма в рублях, без копеек.
  final num? amount;

  /// Сумма названа приблизительно — это не ошибка: точную посчитает пристав.
  final bool? approximate;

  /// Период задолженности, необязателен (⏳ Q55, К13).
  final Period? period;

  /// Есть ли постановление о расчёте задолженности.
  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? hasCalcOrder;

  /// Дата постановления о расчёте — при [hasCalcOrder] `yes`.
  @DateOnlyNullableJson()
  final DateTime? calcDate;

  /// «Запрашивали помесячный расчёт?» — при [hasCalcOrder] не `yes`.
  /// Контракт допускает только `yes | no`; `unknown` анкета не ставит.
  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? calcRequested;

  Map<String, dynamic> toJson() => _$DebtToJson(this);

  @override
  List<Object?> get props => [
    amount,
    approximate,
    period,
    hasCalcOrder,
    calcDate,
    calcRequested,
  ];
}
