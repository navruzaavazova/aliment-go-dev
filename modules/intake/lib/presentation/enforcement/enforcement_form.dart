import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/utils.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/shared/intake_input.dart';
import 'package:intake/presentation/shared/intake_step_form.dart';

/// Поля S4.4 в порядке экрана.
enum EnforcementField {
  /// «Каким способом направляли?» — «Подача листа» при «не возбуждено»
  /// и направленном листе (D84). Поле выбора, текста у него нет.
  writChannel,

  /// «Дата получения ваших документов…» — «Подача листа» при «не
  /// возбуждено» и направленном листе.
  writReceivedAt,
  number,
  openedAt,
  closedAt,

  /// Регион — первым в группе ОСП: к нему прокрутка, если он не выбран.
  /// Поле выбора, текста у него нет.
  region,
  ospName,
  ospAddress,
  bailiffName,
  ospHeadName,

  /// «Что известно о работе и имуществе» — «Подача листа» при «не
  /// возбуждено», лист не направляли (К-34, D84). Необязательное.
  knownInfo,
  debtAmount,
  debtPeriodFrom,
  debtPeriodTo,
  calcDate,
}

/// Форма S4.4 — производство и долг (SPEC §3); при «не возбуждено» —
/// «Подача листа» (D73).
///
/// Статус выбирают на шаге 1 анкеты, здесь он только читается: форма
/// получает его из черновика, а сохранённую форму шага — через [withStatus].
/// Состав полей следует статусу:
/// - «Возбуждено» — номер, дата, пристав, начальник, «Проверяли на сайте
///   ФССП», ОСП, долг с веткой постановления о расчёте;
/// - «Окончено» — то же с датой и вопросами окончания (основание, утеря
///   листа, постановление об окончании на руках);
/// - «Не возбуждено» — «Подача листа» по ответу о листе с шага 1 (D84):
///   «да» — способ и дата получения, оба обязательны; «нет» — ОСП
///   с начальником и «Что известно о работе и имуществе». Долга нет.
/// Ввод скрытых полей стирается, а черновик собирается через
/// `EnforcementDraft.withStatus` (D47).
///
/// Обязательны регион (ответ клиента 3.2, D67) — везде, где есть ОСП,
/// и сумма долга (ответ клиента 17) — при «возбуждено» и «окончено»; сумма
/// 0 — «долга нет». Даты проверяются
/// по формату и «не позже сегодняшней», сумма — «только цифры». ОСП — два
/// необязательных поля ручного ввода; справочника нет (⏳ Q13, D55). Пустое
/// уходит как `null`. Ответы-чипы необязательны.
///
/// Период долга необязателен, но неполный — ошибка: «по» без «с» — у «с»,
/// «с» без «по» и без «по сегодня» — у «по». Ветка постановления о расчёте:
/// «да» — дата постановления, «нет» и «не знаю» — «запрашивали помесячный
/// расчёт»; смена ответа стирает скрытую ветку.
class EnforcementForm extends Equatable
    implements IntakeStepForm<EnforcementField> {
  const EnforcementForm({
    this.status = EnforcementForm.defaultStatus,
    this.number = '',
    this.openedAt = '',
    this.closedAt = '',
    this.inFsspDatabase,
    this.region,
    this.ospName = '',
    this.ospAddress = '',
    this.bailiffName = '',
    this.ospHeadName = '',
    this.isOspHeadNameUnknown = false,
    this.debtAmount = '',
    this.isDebtApproximate = false,
    this.debtPeriodFrom = '',
    this.debtPeriodTo = '',
    this.isDebtPeriodToToday = false,
    this.hasCalcOrder,
    this.calcDate = '',
    this.calcRequested,
    this.writSent,
    this.writChannel,
    this.writReceivedAt = '',
    this.closedReason,
    this.writLost,
    this.closingOrderOnHand,
    this.knownInfo = '',
  });

  factory EnforcementForm.fromDraft(EnforcementDraft draft) => EnforcementForm(
    status: statusOf(draft),
    number: draft.number ?? '',
    openedAt: _dateText(draft.openedAt),
    closedAt: _dateText(draft.closedAt),
    inFsspDatabase: draft.inFsspDatabase,
    region: draft.region,
    ospName: draft.ospName ?? '',
    ospAddress: draft.ospAddress ?? '',
    bailiffName: draft.bailiffName ?? '',
    ospHeadName: draft.ospHeadName.valueOrNull ?? '',
    isOspHeadNameUnknown: draft.ospHeadName.isUnknown,
    debtAmount: switch (draft.debtAmount) {
      final amount? => AmountInput.format(amount),
      null => '',
    },
    isDebtApproximate: draft.debtApproximate ?? false,
    debtPeriodFrom: _dateText(draft.debtPeriodFrom),
    debtPeriodTo: _dateText(draft.debtPeriodTo),
    isDebtPeriodToToday: draft.debtPeriodToToday,
    hasCalcOrder: draft.hasCalcOrder,
    calcDate: _dateText(draft.calcDate),
    calcRequested: draft.calcRequested,
    writSent: draft.writSent,
    writChannel: draft.writChannel,
    writReceivedAt: _dateText(draft.writReceivedAt),
    closedReason: draft.closedReason,
    writLost: draft.writLost,
    closingOrderOnHand: draft.closingOrderOnHand,
    knownInfo: draft.knownInfo ?? '',
  );

  /// Предел поля «Что известно о работе и имуществе» — `maxLength`
  /// контракта (`debtor_profile.known_info`, D84).
  static const int knownInfoMaxLength = 500;

  /// Статус не выбран или `unknown` из данных — поля как у «Возбуждено»:
  /// маршрут у таких черновиков полный (`IntakeRoute`).
  static const EnforcementStatus defaultStatus = EnforcementStatus.active;

  /// Статус черновика, каким его показывает S4.4.
  static EnforcementStatus statusOf(EnforcementDraft draft) =>
      switch (draft.status) {
        EnforcementStatus.unknown || null => defaultStatus,
        final status => status,
      };

  /// Маркер «не менять» для [_copy]: у nullable-ответа `null` — значение.
  static const Object _keep = Object();

  final EnforcementStatus status;
  final String number;

  /// Даты — как введены в поле `дд.мм.гггг`.
  final String openedAt;
  final String closedAt;

  /// «Проверяли на сайте ФССП?» — да / нет; `unknown` экран не ставит.
  final YesNoUnknown? inFsspDatabase;

  /// Код субъекта РФ; `null` — не выбран, «Дальше» не пустит (D67).
  final String? region;

  /// Сайт управления ФССП региона — «Открыть сайт» у полей ОСП; `null` —
  /// регион не выбран или его кода нет в `RuRegions`: плашка без кнопки.
  Uri? get regionSite => FsspRegionSite.url(region);

  /// ОСП как введён — название и адрес отдела.
  final String ospName;
  final String ospAddress;

  final String bailiffName;
  final String ospHeadName;
  final bool isOspHeadNameUnknown;

  /// Как введено: «320 000» или вставленное «320 000,50».
  final String debtAmount;

  /// «Примерная» — не ошибка: точную посчитает пристав.
  final bool isDebtApproximate;

  /// `null` — на вопрос о постановлении ещё не ответили.
  final YesNoUnknown? hasCalcOrder;

  /// Период долга как введён; «по сегодня» выключает поле «по».
  final String debtPeriodFrom;
  final String debtPeriodTo;
  final bool isDebtPeriodToToday;

  /// Дата постановления о расчёте как введена.
  final String calcDate;

  /// «Запрашивали помесячный расчёт?» — да / нет.
  final YesNoUnknown? calcRequested;

  /// «Вы уже направляли исполнительный лист в ОСП?» — ответ шага 1 (D84),
  /// здесь только читается; `null` — не ответили.
  final bool? writSent;

  /// «Каким способом направляли?» — канцелярия или почта.
  final SubmissionChannel? writChannel;

  /// «Дата получения ваших документов…» как введена.
  final String writReceivedAt;

  final ClosedReason? closedReason;
  final WritLost? writLost;
  final YesNoUnknown? closingOrderOnHand;

  /// «Что известно о работе и имуществе» как введено.
  final String knownInfo;

  /// Номер, дата возбуждения, пристав и начальник ОСП.
  bool get showsProceedings => status != EnforcementStatus.notOpened;

  /// Дата окончания и вопросы окончания.
  bool get showsClosing => status == EnforcementStatus.closed;

  /// Дата окончания — постановление об окончании нужно для жалобы.
  bool get showsClosedAt => showsClosing;

  /// «Проверяли на сайте ФССП?» — при возбуждённом и оконченном ИП.
  bool get showsFsspCheck => showsProceedings;

  /// «Подача листа» — производства ещё нет.
  bool get showsWritDelivery => status == EnforcementStatus.notOpened;

  /// Способ и дата получения — лист направляли.
  bool get showsWritReceipt => showsWritDelivery && (writSent ?? false);

  /// ОСП с регионом — везде, кроме направленного листа (D84).
  bool get showsOsp => !showsWritReceipt;

  /// Подсказка «Найдите ОСП…», начальник ОСП в секции отдела и «Что
  /// известно о работе и имуществе» — лист ещё не направляли (D84).
  bool get showsOspSearch => showsWritDelivery && !showsWritReceipt;

  /// «Что известно о работе и имуществе» — там же, где «Найдите ОСП…».
  bool get showsKnownInfo => showsOspSearch;

  /// Долг — только у производства: при «не возбуждено» не спрашивается
  /// (D84).
  bool get showsDebt => showsProceedings;

  /// Вопрос о постановлении о расчёте — расчёт бывает только в производстве.
  bool get showsCalcOrder => showsProceedings;

  /// Дата постановления — есть постановление о расчёте.
  bool get showsCalcDate => showsCalcOrder && hasCalcOrder == YesNoUnknown.yes;

  /// «Запрашивали помесячный расчёт?» — постановления нет или не знают.
  bool get showsCalcRequested =>
      showsCalcOrder &&
      (hasCalcOrder == YesNoUnknown.no || hasCalcOrder == YesNoUnknown.unknown);

  /// Текст поля — для контроллеров вида.
  String textOf(EnforcementField field) => switch (field) {
    EnforcementField.writChannel => '',
    EnforcementField.writReceivedAt => writReceivedAt,
    EnforcementField.number => number,
    EnforcementField.openedAt => openedAt,
    EnforcementField.closedAt => closedAt,
    EnforcementField.ospName => ospName,
    EnforcementField.ospAddress => ospAddress,
    EnforcementField.bailiffName => bailiffName,
    EnforcementField.ospHeadName => ospHeadName,
    EnforcementField.region => '',
    EnforcementField.knownInfo => knownInfo,
    EnforcementField.debtAmount => debtAmount,
    EnforcementField.debtPeriodFrom => debtPeriodFrom,
    EnforcementField.debtPeriodTo => debtPeriodTo,
    EnforcementField.calcDate => calcDate,
  };

  EnforcementForm withText(EnforcementField field, String value) =>
      switch (field) {
        // Способ — выбор чипом ([withWritChannel]), не текст.
        EnforcementField.writChannel => this,
        EnforcementField.writReceivedAt => _copy(writReceivedAt: value),
        EnforcementField.number => _copy(number: value),
        EnforcementField.openedAt => _copy(openedAt: value),
        EnforcementField.closedAt => _copy(closedAt: value),
        EnforcementField.ospName => _copy(ospName: value),
        EnforcementField.ospAddress => _copy(ospAddress: value),
        EnforcementField.bailiffName => _copy(bailiffName: value),
        EnforcementField.ospHeadName => _copy(ospHeadName: value),
        // Регион — выбор из списка ([withRegion]), не текст.
        EnforcementField.region => this,
        EnforcementField.knownInfo => _copy(knownInfo: value),
        EnforcementField.debtAmount => _copy(debtAmount: value),
        EnforcementField.debtPeriodFrom => _copy(debtPeriodFrom: value),
        EnforcementField.debtPeriodTo => _copy(debtPeriodTo: value),
        EnforcementField.calcDate => _copy(calcDate: value),
      };

  /// Статус с шага 1: ввод полей, которых при нём нет, стирается. Форма,
  /// введённая до смены статуса, возвращается в сессию анкеты уже другой.
  EnforcementForm withStatus(EnforcementStatus value) {
    final isOpened = value != EnforcementStatus.notOpened;
    final isClosed = value == EnforcementStatus.closed;

    return EnforcementForm(
      status: value,
      number: isOpened ? number : '',
      openedAt: isOpened ? openedAt : '',
      closedAt: isClosed ? closedAt : '',
      inFsspDatabase: isOpened ? inFsspDatabase : null,
      region: region,
      ospName: ospName,
      ospAddress: ospAddress,
      bailiffName: isOpened ? bailiffName : '',
      ospHeadName: ospHeadName,
      isOspHeadNameUnknown: isOspHeadNameUnknown,
      debtAmount: debtAmount,
      isDebtApproximate: isDebtApproximate,
      debtPeriodFrom: debtPeriodFrom,
      debtPeriodTo: debtPeriodTo,
      isDebtPeriodToToday: isDebtPeriodToToday,
      hasCalcOrder: isOpened ? hasCalcOrder : null,
      calcDate: isOpened ? calcDate : '',
      calcRequested: isOpened ? calcRequested : null,
      writSent: isOpened ? null : writSent,
      writChannel: isOpened ? null : writChannel,
      writReceivedAt: isOpened ? '' : writReceivedAt,
      closedReason: isClosed ? closedReason : null,
      writLost: isClosed ? writLost : null,
      closingOrderOnHand: isClosed ? closingOrderOnHand : null,
      knownInfo: isOpened ? '' : knownInfo,
    );
  }

  /// «Не знаю» или «Ввести» у начальника ОСП. «Не знаю» стирает введённое.
  EnforcementForm withOspHeadUnknown({required bool isUnknown}) => _copy(
    ospHeadName: isUnknown ? '' : ospHeadName,
    isOspHeadNameUnknown: isUnknown,
  );

  EnforcementForm withDebtApproximate({required bool isApproximate}) =>
      _copy(isDebtApproximate: isApproximate);

  /// Регион выбран или сброшен (`null`). ОСП не трогает: справочника нет,
  /// отдел введён руками (D55).
  EnforcementForm withRegion(String? code) => _copy(region: code);

  EnforcementForm withFsspChecked(YesNoUnknown value) =>
      _copy(inFsspDatabase: value);

  /// «По сегодня»: включили — введённое «по» стирается, выключили — «по»
  /// пустое.
  EnforcementForm withPeriodToToday({required bool isToToday}) =>
      _copy(debtPeriodTo: '', isDebtPeriodToToday: isToToday);

  /// Ответ о постановлении: ввод скрытой ветки стирается.
  EnforcementForm withCalcOrder(YesNoUnknown value) {
    final hasOrder = value == YesNoUnknown.yes;

    return _copy(
      hasCalcOrder: value,
      calcDate: hasOrder ? calcDate : '',
      calcRequested: hasOrder ? null : calcRequested,
    );
  }

  EnforcementForm withCalcRequested(YesNoUnknown value) =>
      _copy(calcRequested: value);

  /// Ответ о листе с шага 1 (D84): «да» стирает ОСП с регионом
  /// и начальником и «Что известно…», не «да» — способ и дату получения.
  /// Форма, введённая до смены ответа, возвращается в сессию уже другой.
  EnforcementForm withWritSent({required bool? isSent}) {
    final isDelivered = isSent ?? false;

    return _copy(
      writSent: isSent,
      writChannel: isDelivered ? writChannel : null,
      writReceivedAt: isDelivered ? writReceivedAt : '',
      region: isDelivered ? null : region,
      ospName: isDelivered ? '' : ospName,
      ospAddress: isDelivered ? '' : ospAddress,
      ospHeadName: isDelivered ? '' : ospHeadName,
      isOspHeadNameUnknown: !isDelivered && isOspHeadNameUnknown,
      knownInfo: isDelivered ? '' : knownInfo,
    );
  }

  EnforcementForm withWritChannel(SubmissionChannel value) =>
      _copy(writChannel: value);

  EnforcementForm withClosedReason(ClosedReason value) =>
      _copy(closedReason: value);

  EnforcementForm withWritLost(WritLost value) => _copy(writLost: value);

  EnforcementForm withClosingOrder(YesNoUnknown value) =>
      _copy(closingOrderOnHand: value);

  @override
  Map<EnforcementField, IntakeError> validate({required DateTime today}) {
    final writReceivedAtError = showsWritReceipt
        ? (IntakeInput.isBlank(writReceivedAt)
              ? IntakeError.submittedAtMissing
              : IntakeInput.dateError(writReceivedAt, today: today))
        : null;
    final openedAtError = showsProceedings
        ? IntakeInput.dateError(openedAt, today: today)
        : null;
    final closedAtError = showsClosedAt
        ? IntakeInput.dateError(closedAt, today: today)
        : null;
    final calcDateError = showsCalcDate
        ? IntakeInput.dateError(calcDate, today: today)
        : null;

    return {
      if (showsWritReceipt && writChannel == null)
        EnforcementField.writChannel: IntakeError.writChannelMissing,
      EnforcementField.writReceivedAt: ?writReceivedAtError,
      EnforcementField.openedAt: ?openedAtError,
      EnforcementField.closedAt: ?closedAtError,
      if (showsOsp && region == null)
        EnforcementField.region: IntakeError.regionMissing,
      if (showsDebt) ...{
        EnforcementField.debtAmount: ?IntakeInput.amountError(
          debtAmount,
          whenEmpty: IntakeError.debtAmountRequired,
        ),
        ..._periodErrors(today),
      },
      EnforcementField.calcDate: ?calcDateError,
    };
  }

  /// Период необязателен, но неполный или перевёрнутый — ошибка у поля:
  /// иначе введённое молча пропало бы.
  Map<EnforcementField, IntakeError> _periodErrors(DateTime today) {
    final fromError = IntakeInput.dateError(debtPeriodFrom, today: today);
    final toError = isDebtPeriodToToday
        ? null
        : IntakeInput.dateError(debtPeriodTo, today: today);
    final hasFrom = !IntakeInput.isBlank(debtPeriodFrom);
    final hasTo = isDebtPeriodToToday || !IntakeInput.isBlank(debtPeriodTo);

    if (fromError != null || toError != null) {
      return {
        EnforcementField.debtPeriodFrom: ?fromError,
        EnforcementField.debtPeriodTo: ?toError,
      };
    }
    if (!hasFrom && hasTo) {
      return {EnforcementField.debtPeriodFrom: IntakeError.periodFromMissing};
    }
    if (hasFrom && !hasTo) {
      return {EnforcementField.debtPeriodTo: IntakeError.periodToMissing};
    }

    final from = IntakeInput.date(debtPeriodFrom);
    final to = isDebtPeriodToToday ? null : IntakeInput.date(debtPeriodTo);
    if (from != null && to != null && to.isBefore(from)) {
      return {EnforcementField.debtPeriodTo: IntakeError.periodOrder};
    }

    return const {};
  }

  /// Черновик шага. «Примерная» пишется только при введённой сумме:
  /// без суммы ей не к чему относиться.
  EnforcementDraft toDraft() {
    final amount = IntakeInput.amount(debtAmount);

    return EnforcementDraft(
      status: status,
      number: IntakeInput.text(number),
      openedAt: IntakeInput.date(openedAt),
      closedAt: IntakeInput.date(closedAt),
      ospName: IntakeInput.text(ospName),
      ospAddress: IntakeInput.text(ospAddress),
      bailiffName: IntakeInput.text(bailiffName),
      ospHeadName: IntakeInput.textValue(
        ospHeadName,
        isUnknown: isOspHeadNameUnknown,
      ),
      debtAmount: amount,
      debtApproximate: amount == null ? null : isDebtApproximate,
      inFsspDatabase: inFsspDatabase,
      region: region,
      debtPeriodFrom: IntakeInput.date(debtPeriodFrom),
      debtPeriodTo: isDebtPeriodToToday ? null : IntakeInput.date(debtPeriodTo),
      debtPeriodToToday: isDebtPeriodToToday,
      hasCalcOrder: hasCalcOrder,
      calcDate: IntakeInput.date(calcDate),
      calcRequested: calcRequested,
      writSent: writSent,
      writChannel: writChannel,
      writReceivedAt: IntakeInput.date(writReceivedAt),
      closedReason: closedReason,
      writLost: writLost,
      closingOrderOnHand: closingOrderOnHand,
      knownInfo: IntakeInput.text(knownInfo),
    ).withStatus(status);
  }

  /// Статус уходит в черновик из формы, но совпадает с черновиком: форма
  /// приводится к его статусу при открытии шага (`EnforcementBloc`), а без
  /// выбранного статуса S4.4 не откроется — `IntakeDraft.resumeStep` ведёт
  /// на шаг 1. Меняет статус только шаг 1.
  @override
  IntakeDraft applyTo(IntakeDraft draft) =>
      draft.copyWith(enforcement: toDraft());

  static String _dateText(DateTime? date) =>
      date == null ? '' : DateInput.format(date);

  /// Копия с заменой. Для nullable-ответов `null` — значение («снять»),
  /// не меняется только то, что не передано.
  EnforcementForm _copy({
    String? number,
    String? openedAt,
    String? closedAt,
    Object? inFsspDatabase = _keep,
    Object? region = _keep,
    String? ospName,
    String? ospAddress,
    String? bailiffName,
    String? ospHeadName,
    bool? isOspHeadNameUnknown,
    String? debtAmount,
    bool? isDebtApproximate,
    String? debtPeriodFrom,
    String? debtPeriodTo,
    bool? isDebtPeriodToToday,
    Object? hasCalcOrder = _keep,
    String? calcDate,
    Object? calcRequested = _keep,
    Object? writSent = _keep,
    Object? writChannel = _keep,
    String? writReceivedAt,
    Object? closedReason = _keep,
    Object? writLost = _keep,
    Object? closingOrderOnHand = _keep,
    String? knownInfo,
  }) => EnforcementForm(
    status: status,
    number: number ?? this.number,
    openedAt: openedAt ?? this.openedAt,
    closedAt: closedAt ?? this.closedAt,
    inFsspDatabase: identical(inFsspDatabase, _keep)
        ? this.inFsspDatabase
        : inFsspDatabase as YesNoUnknown?,
    region: identical(region, _keep) ? this.region : region as String?,
    ospName: ospName ?? this.ospName,
    ospAddress: ospAddress ?? this.ospAddress,
    bailiffName: bailiffName ?? this.bailiffName,
    ospHeadName: ospHeadName ?? this.ospHeadName,
    isOspHeadNameUnknown: isOspHeadNameUnknown ?? this.isOspHeadNameUnknown,
    debtAmount: debtAmount ?? this.debtAmount,
    isDebtApproximate: isDebtApproximate ?? this.isDebtApproximate,
    debtPeriodFrom: debtPeriodFrom ?? this.debtPeriodFrom,
    debtPeriodTo: debtPeriodTo ?? this.debtPeriodTo,
    isDebtPeriodToToday: isDebtPeriodToToday ?? this.isDebtPeriodToToday,
    hasCalcOrder: identical(hasCalcOrder, _keep)
        ? this.hasCalcOrder
        : hasCalcOrder as YesNoUnknown?,
    calcDate: calcDate ?? this.calcDate,
    calcRequested: identical(calcRequested, _keep)
        ? this.calcRequested
        : calcRequested as YesNoUnknown?,
    writSent: identical(writSent, _keep) ? this.writSent : writSent as bool?,
    writChannel: identical(writChannel, _keep)
        ? this.writChannel
        : writChannel as SubmissionChannel?,
    writReceivedAt: writReceivedAt ?? this.writReceivedAt,
    closedReason: identical(closedReason, _keep)
        ? this.closedReason
        : closedReason as ClosedReason?,
    writLost: identical(writLost, _keep)
        ? this.writLost
        : writLost as WritLost?,
    closingOrderOnHand: identical(closingOrderOnHand, _keep)
        ? this.closingOrderOnHand
        : closingOrderOnHand as YesNoUnknown?,
    knownInfo: knownInfo ?? this.knownInfo,
  );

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
    isOspHeadNameUnknown,
    debtAmount,
    isDebtApproximate,
    debtPeriodFrom,
    debtPeriodTo,
    isDebtPeriodToToday,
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
