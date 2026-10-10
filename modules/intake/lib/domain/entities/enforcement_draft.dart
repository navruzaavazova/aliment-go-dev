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
/// ОСП — ручной ввод названия и адреса, пока справочника нет (⏳ Q13, D55):
/// [ospName] и [ospAddress] необязательны, пустое — `null`. Регион — код
/// субъекта из `RuRegions`, необязателен до ответа клиента (⏳ Q55 К2).
///
/// Период долга хранится как введён — «с», «по» и «по сегодня» по отдельности,
/// `Period` контракта собирает маппер фактов.
@JsonSerializable(fieldRename: FieldRename.snake)
class EnforcementDraft extends Equatable {
  const EnforcementDraft({
    this.status,
    this.number,
    this.openedAt,
    this.closedAt,
    this.inFsspDatabase,
    this.region,
    this.ospName,
    this.ospAddress,
    this.bailiffName,
    this.ospHeadName = const FieldEmpty(),
    this.debtAmount,
    this.debtApproximate,
    this.debtPeriodFrom,
    this.debtPeriodTo,
    this.debtPeriodToToday = false,
    this.hasCalcOrder,
    this.calcDate,
    this.calcRequested,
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

  /// «Проверяли на сайте ФССП?» — только при возбуждённом или оконченном ИП.
  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? inFsspDatabase;

  /// Код субъекта РФ (`RuRegions`).
  final String? region;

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

  @DateOnlyNullableJson()
  final DateTime? debtPeriodFrom;

  @DateOnlyNullableJson()
  final DateTime? debtPeriodTo;

  /// «По сегодня»: [debtPeriodTo] при нём пустое.
  final bool debtPeriodToToday;

  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? hasCalcOrder;

  /// Дата постановления о расчёте — при [hasCalcOrder] `yes`.
  @DateOnlyNullableJson()
  final DateTime? calcDate;

  /// «Запрашивали помесячный расчёт?» — при [hasCalcOrder] не `yes`.
  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? calcRequested;

  /// Период долга контракта: без «с» периода нет, «по сегодня» — `to: null`.
  Period? get debtPeriod => switch (debtPeriodFrom) {
    final from? => Period(
      from: from,
      to: debtPeriodToToday ? null : debtPeriodTo,
    ),
    null => null,
  };

  /// Выбор статуса производства: поля, которых при нём нет на экране,
  /// стираются в самом черновике (D47).
  ///
  /// «Не возбуждено» оставляет только ОСП и долг как оценку взыскателя,
  /// «Возбуждено» — всё, кроме даты окончания, «Окончено» — всё. Статус
  /// `unknown` в интерфейсе не выбирается; пришёл из данных — поля не трогаем.
  /// «Проверяли на сайте ФССП» при «не возбуждено» не спрашивается.
  ///
  /// Ветка постановления о расчёте чистится здесь же (`withCalcOrder`):
  /// черновик собирается одним проходом.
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
      inFsspDatabase: isOpened ? inFsspDatabase : null,
      region: region,
      ospName: ospName,
      ospAddress: ospAddress,
      bailiffName: isOpened ? bailiffName : null,
      ospHeadName: isOpened ? ospHeadName : const FieldEmpty(),
      debtAmount: debtAmount,
      debtApproximate: debtApproximate,
      debtPeriodFrom: debtPeriodFrom,
      debtPeriodTo: debtPeriodTo,
      debtPeriodToToday: debtPeriodToToday,
      hasCalcOrder: hasCalcOrder,
      calcDate: calcDate,
      calcRequested: calcRequested,
    ).withCalcOrder(hasCalcOrder);
  }

  /// Ответ о постановлении о расчёте: «да» оставляет дату постановления,
  /// «нет» и «не знаю» — вопрос «запрашивали помесячный расчёт», скрытое
  /// стирается (D47). Без ответа видна ни одна из веток — стираются обе.
  EnforcementDraft withCalcOrder(YesNoUnknown? value) {
    final hasOrder = value == YesNoUnknown.yes;
    final isAnswered = value != null;

    return EnforcementDraft(
      status: status,
      number: number,
      openedAt: openedAt,
      closedAt: closedAt,
      inFsspDatabase: inFsspDatabase,
      region: region,
      ospName: ospName,
      ospAddress: ospAddress,
      bailiffName: bailiffName,
      ospHeadName: ospHeadName,
      debtAmount: debtAmount,
      debtApproximate: debtApproximate,
      debtPeriodFrom: debtPeriodFrom,
      debtPeriodTo: debtPeriodTo,
      debtPeriodToToday: debtPeriodToToday,
      hasCalcOrder: value,
      calcDate: hasOrder ? calcDate : null,
      calcRequested: isAnswered && !hasOrder ? calcRequested : null,
    );
  }

  Map<String, dynamic> toJson() => _$EnforcementDraftToJson(this);

  @override
  List<Object?> get props => [
    status,
    number,
    openedAt,
    closedAt,
    inFsspDatabase,
    region,
    ospName,
    ospAddress,
    bailiffName,
    ospHeadName,
    debtAmount,
    debtApproximate,
    debtPeriodFrom,
    debtPeriodTo,
    debtPeriodToToday,
    hasCalcOrder,
    calcDate,
    calcRequested,
  ];
}
