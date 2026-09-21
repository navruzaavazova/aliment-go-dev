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
/// ОСП анкета не собирает до справочника: его источник не выбран
/// (`SPEC` §7.1), поле на экране — заглушка, [ospName] и [ospAddress]
/// остаются пустыми (AG-0010).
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

  /// Выбор статуса производства: поля, которых при нём нет на экране,
  /// стираются в самом черновике (D47).
  ///
  /// «Не возбуждено» оставляет только ОСП и долг как оценку взыскателя,
  /// «Возбуждено» — всё, кроме даты окончания, «Окончено» — всё. Статус
  /// `unknown` в интерфейсе не выбирается; пришёл из данных — поля не трогаем.
  EnforcementDraft withStatus(EnforcementStatus status) {
    final isOpened = status != EnforcementStatus.notOpened;
    final isClosed =
        status == EnforcementStatus.closed ||
        status == EnforcementStatus.unknown;

    return EnforcementDraft(
      status: status,
      number: isOpened ? number : null,
      openedAt: isOpened ? openedAt : null,
      closedAt: isClosed ? closedAt : null,
      ospName: ospName,
      ospAddress: ospAddress,
      bailiffName: isOpened ? bailiffName : null,
      ospHeadName: isOpened ? ospHeadName : const FieldEmpty(),
      debtAmount: debtAmount,
      debtApproximate: debtApproximate,
      hasCalcOrder: hasCalcOrder,
    );
  }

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
