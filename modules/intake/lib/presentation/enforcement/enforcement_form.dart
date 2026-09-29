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
  ospName,
  ospAddress,
  bailiffName,
  ospHeadName,
  debtAmount,
}

/// Форма S4.4 — производство и долг (SPEC §3).
///
/// Статус всегда выбран: `SegmentedTabs` стоит на «Возбуждено», и оно
/// пишется в форму. Состав полей следует статусу: «Не возбуждено»
/// оставляет ОСП и долг, «Возбуждено» — всё, кроме даты окончания,
/// «Окончено» — всё. Смена статуса стирает ввод скрытых полей, а черновик
/// собирается через `EnforcementDraft.withStatus` (D47).
///
/// Обязателен только статус; даты проверяются по формату и «не позже
/// сегодняшней», сумма — «только цифры». ОСП — два необязательных поля
/// ручного ввода, название и адрес, при любом статусе; справочника нет
/// (⏳ Q13, D55). Пустое уходит как `null`.
class EnforcementForm extends Equatable
    implements IntakeStepForm<EnforcementField> {
  const EnforcementForm({
    this.status = EnforcementForm.defaultStatus,
    this.number = '',
    this.openedAt = '',
    this.closedAt = '',
    this.ospName = '',
    this.ospAddress = '',
    this.bailiffName = '',
    this.ospHeadName = '',
    this.isOspHeadNameUnknown = false,
    this.debtAmount = '',
    this.isDebtApproximate = false,
    this.hasCalcOrder,
  });

  factory EnforcementForm.fromDraft(EnforcementDraft draft) => EnforcementForm(
    status: switch (draft.status) {
      EnforcementStatus.unknown || null => defaultStatus,
      final status => status,
    },
    number: draft.number ?? '',
    openedAt: _dateText(draft.openedAt),
    closedAt: _dateText(draft.closedAt),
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
    hasCalcOrder: draft.hasCalcOrder,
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

  /// Номер, дата возбуждения, пристав и начальник ОСП.
  bool get showsProceedings => status != EnforcementStatus.notOpened;

  /// Дата окончания — постановление об окончании нужно для жалобы.
  bool get showsClosedAt => status == EnforcementStatus.closed;

  /// Текст поля — для контроллеров вида.
  String textOf(EnforcementField field) => switch (field) {
    EnforcementField.number => number,
    EnforcementField.openedAt => openedAt,
    EnforcementField.closedAt => closedAt,
    EnforcementField.ospName => ospName,
    EnforcementField.ospAddress => ospAddress,
    EnforcementField.bailiffName => bailiffName,
    EnforcementField.ospHeadName => ospHeadName,
    EnforcementField.debtAmount => debtAmount,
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
        EnforcementField.debtAmount => copyWith(debtAmount: value),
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
      ospName: ospName,
      ospAddress: ospAddress,
      bailiffName: isOpened ? bailiffName : '',
      ospHeadName: isOpened ? ospHeadName : '',
      isOspHeadNameUnknown: isOpened && isOspHeadNameUnknown,
      debtAmount: debtAmount,
      isDebtApproximate: isDebtApproximate,
      hasCalcOrder: hasCalcOrder,
    );
  }

  /// «Не знаю» или «Ввести» у начальника ОСП. «Не знаю» стирает введённое.
  EnforcementForm withOspHeadUnknown({required bool isUnknown}) => copyWith(
    ospHeadName: isUnknown ? '' : ospHeadName,
    isOspHeadNameUnknown: isUnknown,
  );

  EnforcementForm withDebtApproximate({required bool isApproximate}) =>
      copyWith(isDebtApproximate: isApproximate);

  EnforcementForm withCalcOrder(YesNoUnknown value) =>
      copyWith(hasCalcOrder: value);

  @override
  Map<EnforcementField, IntakeError> validate({required DateTime today}) {
    final openedAtError = showsProceedings
        ? IntakeInput.dateError(openedAt, today: today)
        : null;
    final closedAtError = showsClosedAt
        ? IntakeInput.dateError(closedAt, today: today)
        : null;

    return {
      EnforcementField.openedAt: ?openedAtError,
      EnforcementField.closedAt: ?closedAtError,
      EnforcementField.debtAmount: ?IntakeInput.amountError(debtAmount),
    };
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
      hasCalcOrder: hasCalcOrder,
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
    YesNoUnknown? hasCalcOrder,
  }) => EnforcementForm(
    status: status,
    number: number ?? this.number,
    openedAt: openedAt ?? this.openedAt,
    closedAt: closedAt ?? this.closedAt,
    ospName: ospName ?? this.ospName,
    ospAddress: ospAddress ?? this.ospAddress,
    bailiffName: bailiffName ?? this.bailiffName,
    ospHeadName: ospHeadName ?? this.ospHeadName,
    isOspHeadNameUnknown: isOspHeadNameUnknown ?? this.isOspHeadNameUnknown,
    debtAmount: debtAmount ?? this.debtAmount,
    isDebtApproximate: isDebtApproximate ?? this.isDebtApproximate,
    hasCalcOrder: hasCalcOrder ?? this.hasCalcOrder,
  );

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
    isOspHeadNameUnknown,
    debtAmount,
    isDebtApproximate,
    hasCalcOrder,
  ];
}
