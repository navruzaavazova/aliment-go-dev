import 'package:alimony_core/models/enums/yes_no_unknown.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'debt.g.dart';

/// Задолженность по алиментам (`Facts.debt`), шаг S4.4.
@JsonSerializable(fieldRename: FieldRename.snake)
class Debt extends Equatable {
  const Debt({this.amount, this.approximate, this.hasCalcOrder});

  factory Debt.fromJson(Map<String, dynamic> json) => _$DebtFromJson(json);

  /// Сумма в рублях, без копеек.
  final num? amount;

  /// Сумма названа приблизительно — это не ошибка: точную посчитает пристав.
  final bool? approximate;

  /// Есть ли постановление о расчёте задолженности.
  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? hasCalcOrder;

  Map<String, dynamic> toJson() => _$DebtToJson(this);

  @override
  List<Object?> get props => [amount, approximate, hasCalcOrder];
}
