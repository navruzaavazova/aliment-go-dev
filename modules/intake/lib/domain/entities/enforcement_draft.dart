import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:intake/json/field_value_json.dart';
import 'package:json_annotation/json_annotation.dart';

part 'enforcement_draft.g.dart';

/// Шаг S4.4 — исполнительное производство и долг (ветки `enforcement`
/// и `debt` фактов).
///
/// Состав заполненных полей зависит от [status]: «не возбуждено» оставляет
/// только ОСП и сумму долга как оценку взыскателя, «окончено» добавляет
/// [closedAt] — постановление об окончании нужно для жалобы.
///
/// ОСП вводится руками: справочника нет, его источник не выбран (`SPEC` §7.1).
@JsonSerializable(fieldRename: FieldRename.snake)
class EnforcementDraft extends Equatable {
  const EnforcementDraft({
    this.status,
    this.number,
    this.openedAt,
    this.closedAt,
    this.ospName,
    this.ospAddress,
    this.bailiffName,
    this.ospHeadName = const FieldEmpty(),
    this.debtAmount,
    this.debtApproximate,
    this.hasCalcOrder,
  });

  factory EnforcementDraft.fromJson(Map<String, dynamic> json) =>
      _$EnforcementDraftFromJson(json);

  @JsonKey(unknownEnumValue: EnforcementStatus.unknown)
  final EnforcementStatus? status;

  final String? number;

  @DateOnlyNullableJson()
  final DateTime? openedAt;

  @DateOnlyNullableJson()
  final DateTime? closedAt;

  final String? ospName;
  final String? ospAddress;
  final String? bailiffName;

  /// Необязателен, у поля есть «Не знаю»: имя нужно только шапке жалобы.
  @FieldValueStringJson()
  final FieldValue<String> ospHeadName;

  /// Целые рубли, без копеек.
  final int? debtAmount;

  /// `true` — сумма названа приблизительно; это не ошибка.
  final bool? debtApproximate;

  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? hasCalcOrder;

  Map<String, dynamic> toJson() => _$EnforcementDraftToJson(this);

  @override
  List<Object?> get props => [
    status,
    number,
    openedAt,
    closedAt,
    ospName,
    ospAddress,
    bailiffName,
    ospHeadName,
    debtAmount,
    debtApproximate,
    hasCalcOrder,
  ];
}
