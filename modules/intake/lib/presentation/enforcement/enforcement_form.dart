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
  debtAmount,
  debtPeriodFrom,
  debtPeriodTo,
  calcDate,
}

/// Форма S4.4 — производство и долг (SPEC §3).
///
/// Статус всегда выбран: `SegmentedTabs` стоит на «Возбуждено», и оно
/// пишется в форму. Состав полей следует статусу: «Не возбуждено»
/// оставляет ОСП и долг, «Возбуждено» — всё, кроме даты окончания,
/// «Окончено» — всё. Смена статуса стирает ввод скрытых полей, а черновик
/// собирается через `EnforcementDraft.withStatus` (D47).
///
/// Обязательны статус, регион (ответ клиента 3.2, D67) и сумма долга (ответ
/// клиента 17); даты проверяются по формату и «не позже сегодняшней», сумма —
/// «только цифры». Регион — код из `RuRegions`, при любом статусе. ОСП — два
/// необязательных поля ручного ввода, название и адрес, при любом статусе;
/// справочника нет (⏳ Q13, D55). Пустое уходит как `null`.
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
  });

  factory EnforcementForm.fromDraft(EnforcementDraft draft) => EnforcementForm(
    status: switch (draft.status) {
      EnforcementStatus.unknown || null => defaultStatus,
      final status => status,
    },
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
  );

  /// Вкладки «Возбуждено · Не возбуждено · Окончено» по порядку.
  static const List<EnforcementStatus> statuses = <EnforcementStatus>[
    EnforcementStatus.active,
    EnforcementStatus.notOpened,
    EnforcementStatus.closed,
  ];

  /// Первая вкладка — «Возбуждено».
  static const EnforcementStatus defaultStatus = EnforcementStatus.active;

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

  /// Номер, дата возбуждения, пристав и начальник ОСП.
  bool get showsProceedings => status != EnforcementStatus.notOpened;

  /// Дата окончания — постановление об окончании нужно для жалобы.
  bool get showsClosedAt => status == EnforcementStatus.closed;

  /// «Проверяли на сайте ФССП?» — при возбуждённом и оконченном ИП.
  bool get showsFsspCheck => showsProceedings;

  /// Дата постановления — есть постановление о расчёте.
  bool get showsCalcDate => hasCalcOrder == YesNoUnknown.yes;

  /// «Запрашивали помесячный расчёт?» — постановления нет или не знают.
  bool get showsCalcRequested =>
      hasCalcOrder == YesNoUnknown.no || hasCalcOrder == YesNoUnknown.unknown;

  /// Текст поля — для контроллеров вида.
  String textOf(EnforcementField field) => switch (field) {
    EnforcementField.number => number,
    EnforcementField.openedAt => openedAt,
    EnforcementField.closedAt => closedAt,
    EnforcementField.ospName => ospName,
    EnforcementField.ospAddress => ospAddress,
    EnforcementField.bailiffName => bailiffName,
    EnforcementField.ospHeadName => ospHeadName,
    EnforcementField.region => '',
    EnforcementField.debtAmount => debtAmount,
    EnforcementField.debtPeriodFrom => debtPeriodFrom,
    EnforcementField.debtPeriodTo => debtPeriodTo,
    EnforcementField.calcDate => calcDate,
  };

  EnforcementForm withText(EnforcementField field, String value) =>
      switch (field) {
        EnforcementField.number => copyWith(number: value),
        EnforcementField.openedAt => copyWith(openedAt: value),
        EnforcementField.closedAt => copyWith(closedAt: value),
        EnforcementField.ospName => copyWith(ospName: value),
        EnforcementField.ospAddress => copyWith(ospAddress: value),
        EnforcementField.bailiffName => copyWith(bailiffName: value),
        EnforcementField.ospHeadName => copyWith(ospHeadName: value),
        // Регион — выбор из списка ([withRegion]), не текст.
        EnforcementField.region => this,
        EnforcementField.debtAmount => copyWith(debtAmount: value),
        EnforcementField.debtPeriodFrom => copyWith(debtPeriodFrom: value),
        EnforcementField.debtPeriodTo => copyWith(debtPeriodTo: value),
        EnforcementField.calcDate => copyWith(calcDate: value),
      };

  /// Смена статуса: ввод полей, которых при нём нет, стирается.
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
      ospHeadName: isOpened ? ospHeadName : '',
      isOspHeadNameUnknown: isOpened && isOspHeadNameUnknown,
      debtAmount: debtAmount,
      isDebtApproximate: isDebtApproximate,
      debtPeriodFrom: debtPeriodFrom,
      debtPeriodTo: debtPeriodTo,
      isDebtPeriodToToday: isDebtPeriodToToday,
      hasCalcOrder: hasCalcOrder,
      calcDate: calcDate,
      calcRequested: calcRequested,
    );
  }

  /// «Не знаю» или «Ввести» у начальника ОСП. «Не знаю» стирает введённое.
  EnforcementForm withOspHeadUnknown({required bool isUnknown}) => copyWith(
    ospHeadName: isUnknown ? '' : ospHeadName,
    isOspHeadNameUnknown: isUnknown,
  );

  EnforcementForm withDebtApproximate({required bool isApproximate}) =>
      copyWith(isDebtApproximate: isApproximate);

  // Ответы и регион собираются полным конструктором, а не `copyWith`:
  // у nullable-ответа `copyWith` не отличит «снять» от «не менять».

  /// Регион выбран или сброшен (`null`). ОСП не трогает: справочника нет,
  /// отдел введён руками (D55).
  EnforcementForm withRegion(String? code) => EnforcementForm(
    status: status,
    number: number,
    openedAt: openedAt,
    closedAt: closedAt,
    inFsspDatabase: inFsspDatabase,
    region: code,
    ospName: ospName,
    ospAddress: ospAddress,
    bailiffName: bailiffName,
    ospHeadName: ospHeadName,
    isOspHeadNameUnknown: isOspHeadNameUnknown,
    debtAmount: debtAmount,
    isDebtApproximate: isDebtApproximate,
    debtPeriodFrom: debtPeriodFrom,
    debtPeriodTo: debtPeriodTo,
    isDebtPeriodToToday: isDebtPeriodToToday,
    hasCalcOrder: hasCalcOrder,
    calcDate: calcDate,
    calcRequested: calcRequested,
  );

  EnforcementForm withFsspChecked(YesNoUnknown value) => EnforcementForm(
    status: status,
    number: number,
    openedAt: openedAt,
    closedAt: closedAt,
    inFsspDatabase: value,
    region: region,
    ospName: ospName,
    ospAddress: ospAddress,
    bailiffName: bailiffName,
    ospHeadName: ospHeadName,
    isOspHeadNameUnknown: isOspHeadNameUnknown,
    debtAmount: debtAmount,
    isDebtApproximate: isDebtApproximate,
    debtPeriodFrom: debtPeriodFrom,
    debtPeriodTo: debtPeriodTo,
    isDebtPeriodToToday: isDebtPeriodToToday,
    hasCalcOrder: hasCalcOrder,
    calcDate: calcDate,
    calcRequested: calcRequested,
  );

  /// «По сегодня»: включили — введённое «по» стирается, выключили — «по»
  /// пустое.
  EnforcementForm withPeriodToToday({required bool isToToday}) =>
      EnforcementForm(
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
        isOspHeadNameUnknown: isOspHeadNameUnknown,
        debtAmount: debtAmount,
        isDebtApproximate: isDebtApproximate,
        debtPeriodFrom: debtPeriodFrom,
        // «По» стирается: по умолчанию оно пустое.
        isDebtPeriodToToday: isToToday,
        hasCalcOrder: hasCalcOrder,
        calcDate: calcDate,
        calcRequested: calcRequested,
      );

  /// Ответ о постановлении: ввод скрытой ветки стирается.
  EnforcementForm withCalcOrder(YesNoUnknown value) {
    final hasOrder = value == YesNoUnknown.yes;

    return EnforcementForm(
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
      isOspHeadNameUnknown: isOspHeadNameUnknown,
      debtAmount: debtAmount,
      isDebtApproximate: isDebtApproximate,
      debtPeriodFrom: debtPeriodFrom,
      debtPeriodTo: debtPeriodTo,
      isDebtPeriodToToday: isDebtPeriodToToday,
      hasCalcOrder: value,
      calcDate: hasOrder ? calcDate : '',
      calcRequested: hasOrder ? null : calcRequested,
    );
  }

  EnforcementForm withCalcRequested(YesNoUnknown value) => EnforcementForm(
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
    isOspHeadNameUnknown: isOspHeadNameUnknown,
    debtAmount: debtAmount,
    isDebtApproximate: isDebtApproximate,
    debtPeriodFrom: debtPeriodFrom,
    debtPeriodTo: debtPeriodTo,
    isDebtPeriodToToday: isDebtPeriodToToday,
    hasCalcOrder: hasCalcOrder,
    calcDate: calcDate,
    calcRequested: value,
  );

  @override
  Map<EnforcementField, IntakeError> validate({required DateTime today}) {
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
      EnforcementField.openedAt: ?openedAtError,
      EnforcementField.closedAt: ?closedAtError,
      if (region == null) EnforcementField.region: IntakeError.regionMissing,
      EnforcementField.debtAmount: ?IntakeInput.amountError(
        debtAmount,
        whenEmpty: IntakeError.debtAmountRequired,
      ),
      ..._periodErrors(today),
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
    ).withStatus(status);
  }

  @override
  IntakeDraft applyTo(IntakeDraft draft) =>
      draft.copyWith(enforcement: toDraft());

  static String _dateText(DateTime? date) =>
      date == null ? '' : DateInput.format(date);

  EnforcementForm copyWith({
    String? number,
    String? openedAt,
    String? closedAt,
    String? ospName,
    String? ospAddress,
    String? bailiffName,
    String? ospHeadName,
    bool? isOspHeadNameUnknown,
    String? debtAmount,
    bool? isDebtApproximate,
    String? debtPeriodFrom,
    String? debtPeriodTo,
    String? calcDate,
  }) => EnforcementForm(
    status: status,
    number: number ?? this.number,
    openedAt: openedAt ?? this.openedAt,
    closedAt: closedAt ?? this.closedAt,
    inFsspDatabase: inFsspDatabase,
    region: region,
    ospName: ospName ?? this.ospName,
    ospAddress: ospAddress ?? this.ospAddress,
    bailiffName: bailiffName ?? this.bailiffName,
    ospHeadName: ospHeadName ?? this.ospHeadName,
    isOspHeadNameUnknown: isOspHeadNameUnknown ?? this.isOspHeadNameUnknown,
    debtAmount: debtAmount ?? this.debtAmount,
    isDebtApproximate: isDebtApproximate ?? this.isDebtApproximate,
    debtPeriodFrom: debtPeriodFrom ?? this.debtPeriodFrom,
    debtPeriodTo: debtPeriodTo ?? this.debtPeriodTo,
    isDebtPeriodToToday: isDebtPeriodToToday,
    hasCalcOrder: hasCalcOrder,
    calcDate: calcDate ?? this.calcDate,
    calcRequested: calcRequested,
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
  ];
}
