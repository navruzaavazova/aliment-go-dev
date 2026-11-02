import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:intake/json/field_value_json.dart';
import 'package:json_annotation/json_annotation.dart';

part 'enforcement_draft.g.dart';

/// Исполнительное производство и долг (ветки `enforcement` и `debt`
/// фактов): [status] — первый шаг анкеты, остальное — шаг S4.4 (AG-0034, D73).
///
/// Состав заполненных полей зависит от [status] (`withStatus`):
/// - «возбуждено» — номер, дата, пристав, начальник, «проверяли на сайте
///   ФССП», ОСП, долг с веткой постановления о расчёте;
/// - «окончено» — то же с [closedAt] (постановление об окончании нужно для
///   жалобы) и вопросами окончания [closedReason], [writLost],
///   [closingOrderOnHand];
/// - «не возбуждено» — «Подача листа» ([writSent], [writChannel],
///   [writReceivedAt]), ОСП и долг без постановления о расчёте: расчёта
///   без производства нет.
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
    this.writSent,
    this.writChannel,
    this.writReceivedAt,
    this.closedReason,
    this.writLost,
    this.closingOrderOnHand,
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

  /// «Вы уже направляли исполнительный лист в ОСП?» — при «не возбуждено».
  final bool? writSent;

  /// Как направлен лист: лично (канцелярия под штамп) или почтой —
  /// при [writSent] `true`.
  @JsonKey(unknownEnumValue: SubmissionChannel.unknown)
  final SubmissionChannel? writChannel;

  /// Дата получения листа ОСП — при [writSent] `true`.
  @DateOnlyNullableJson()
  final DateTime? writReceivedAt;

  /// Основание окончания — при «окончено».
  @JsonKey(unknownEnumValue: ClosedReason.unknown)
  final ClosedReason? closedReason;

  /// «Терялся ли исполнительный лист?» — при «окончено».
  @JsonKey(unknownEnumValue: WritLost.unknown)
  final WritLost? writLost;

  /// «Есть ли на руках постановление об окончании?» — при «окончено».
  @JsonKey(unknownEnumValue: YesNoUnknown.unknown)
  final YesNoUnknown? closingOrderOnHand;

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
  /// «Не возбуждено» оставляет ОСП, долг как оценку взыскателя и «Подачу
  /// листа», «Возбуждено» — производство, ОСП и долг, «Окончено» — то же
  /// с датой и вопросами окончания. Статус `unknown` в интерфейсе
  /// не выбирается; пришёл из данных — поля не трогаем. «Проверяли на сайте
  /// ФССП» и постановление о расчёте при «не возбуждено» не спрашиваются.
  ///
  /// Ветки постановления о расчёте и «Подачи листа» чистятся здесь же
  /// (`withCalcOrder`, `withWritSent`): черновик собирается одним проходом.
  EnforcementDraft withStatus(EnforcementStatus status) {
    final isUnknown = status == EnforcementStatus.unknown;
    final isOpened = status != EnforcementStatus.notOpened;
    final isClosed = status == EnforcementStatus.closed || isUnknown;
    final isNotOpened = status == EnforcementStatus.notOpened || isUnknown;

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
          hasCalcOrder: isOpened ? hasCalcOrder : null,
          calcDate: calcDate,
          calcRequested: calcRequested,
          writSent: isNotOpened ? writSent : null,
          writChannel: writChannel,
          writReceivedAt: writReceivedAt,
          closedReason: isClosed ? closedReason : null,
          writLost: isClosed ? writLost : null,
          closingOrderOnHand: isClosed ? closingOrderOnHand : null,
        )
        .withCalcOrder(isOpened ? hasCalcOrder : null)
        .withWritSent(isSent: isNotOpened ? writSent : null);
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
      writSent: writSent,
      writChannel: writChannel,
      writReceivedAt: writReceivedAt,
      closedReason: closedReason,
      writLost: writLost,
      closingOrderOnHand: closingOrderOnHand,
    );
  }

  /// Ответ «направляли ли лист»: не «да» — способ и дата получения
  /// стираются (D47).
  EnforcementDraft withWritSent({required bool? isSent}) {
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
      hasCalcOrder: hasCalcOrder,
      calcDate: calcDate,
      calcRequested: calcRequested,
      writSent: isSent,
      writChannel: isSent == true ? writChannel : null,
      writReceivedAt: isSent == true ? writReceivedAt : null,
      closedReason: closedReason,
      writLost: writLost,
      closingOrderOnHand: closingOrderOnHand,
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
    writSent,
    writChannel,
    writReceivedAt,
    closedReason,
    writLost,
    closingOrderOnHand,
  ];
}
