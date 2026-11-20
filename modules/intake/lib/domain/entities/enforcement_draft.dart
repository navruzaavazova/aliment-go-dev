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
/// - «не возбуждено» — ответ о листе [writSent] (шаг 1, D84) и «Подача
///   листа»: «да» — способ [writChannel] и дата [writReceivedAt]; «нет» —
///   ОСП с начальником и [knownInfo]. Долг в этой ветке анкета не спрашивает
///   и не отправляет: поля долга остаются в черновике как были.
///
/// ОСП — ручной ввод названия и адреса, пока справочника нет (⏳ Q13, D55):
/// [ospName] и [ospAddress] необязательны, пустое — `null`. Регион — код
/// субъекта из `RuRegions`, обязателен (D67), кроме «не возбуждено» + «да».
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
    this.knownInfo,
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

  /// «Что известно о работе и имуществе» (`debtor_profile.known_info`,
  /// К-34, D84) — при «не возбуждено», когда лист ещё не направляли.
  /// Свободный текст до 500 символов, **ПДн**; пустое — `null`.
  final String? knownInfo;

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
  /// «Не возбуждено» оставляет ответ о листе и его ветку ([withWritSent]),
  /// «Возбуждено» — производство, ОСП и долг, «Окончено» — то же с датой
  /// и вопросами окончания. Статус `unknown` в интерфейсе не выбирается;
  /// пришёл из данных — поля не трогаем. «Проверяли на сайте ФССП»
  /// и постановление о расчёте при «не возбуждено» не спрашиваются. Долг
  /// при «не возбуждено» не спрашивается, но и не стирается: анкета его
  /// не отправляет, и сервер хранит прежний (D84).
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
          ospHeadName: ospHeadName,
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
          knownInfo: isNotOpened ? knownInfo : null,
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
      knownInfo: knownInfo,
    );
  }

  /// Поля «Подачи листа» обеих веток — из [source], остальное — своё:
  /// анкета готового дела при смене ответа о листе возвращает ветку
  /// к значениям дела (`IntakeDraft.withWritSentChanged`, D84). Скрытую
  /// ветку затем стирает [withWritSent].
  EnforcementDraft withWritBranchOf(EnforcementDraft source) =>
      EnforcementDraft(
        status: status,
        number: number,
        openedAt: openedAt,
        closedAt: closedAt,
        inFsspDatabase: inFsspDatabase,
        region: source.region,
        ospName: source.ospName,
        ospAddress: source.ospAddress,
        bailiffName: bailiffName,
        ospHeadName: source.ospHeadName,
        debtAmount: debtAmount,
        debtApproximate: debtApproximate,
        debtPeriodFrom: debtPeriodFrom,
        debtPeriodTo: debtPeriodTo,
        debtPeriodToToday: debtPeriodToToday,
        hasCalcOrder: hasCalcOrder,
        calcDate: calcDate,
        calcRequested: calcRequested,
        writSent: writSent,
        writChannel: source.writChannel,
        writReceivedAt: source.writReceivedAt,
        closedReason: closedReason,
        writLost: writLost,
        closingOrderOnHand: closingOrderOnHand,
        knownInfo: source.knownInfo,
      );

  /// Ответ «направляли ли лист» (D47, D84): «да» — стираются ОСП с регионом
  /// и начальником и [knownInfo]: «Подача листа» спрашивает только способ
  /// и дату; не «да» — стираются способ и дата получения.
  EnforcementDraft withWritSent({required bool? isSent}) {
    final isDelivered = isSent ?? false;

    return EnforcementDraft(
      status: status,
      number: number,
      openedAt: openedAt,
      closedAt: closedAt,
      inFsspDatabase: inFsspDatabase,
      region: isDelivered ? null : region,
      ospName: isDelivered ? null : ospName,
      ospAddress: isDelivered ? null : ospAddress,
      bailiffName: bailiffName,
      ospHeadName: isDelivered ? const FieldEmpty() : ospHeadName,
      debtAmount: debtAmount,
      debtApproximate: debtApproximate,
      debtPeriodFrom: debtPeriodFrom,
      debtPeriodTo: debtPeriodTo,
      debtPeriodToToday: debtPeriodToToday,
      hasCalcOrder: hasCalcOrder,
      calcDate: calcDate,
      calcRequested: calcRequested,
      writSent: isSent,
      writChannel: isDelivered ? writChannel : null,
      writReceivedAt: isDelivered ? writReceivedAt : null,
      closedReason: closedReason,
      writLost: writLost,
      closingOrderOnHand: closingOrderOnHand,
      knownInfo: isDelivered ? null : knownInfo,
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
    knownInfo,
  ];
}
