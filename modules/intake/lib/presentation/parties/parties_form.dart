import 'package:common_base/utils.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/shared/intake_input.dart';
import 'package:intake/presentation/shared/intake_step_form.dart';

/// Поля S4.1 в порядке экрана — по нему идёт прокрутка к первой ошибке.
enum PartiesField {
  creditorFullName,
  creditorAddress,
  creditorPhone,
  creditorEmail,
  debtorFullName,
  debtorBirthDate,
  debtorAddressRegistration,
  debtorAddressActual,
}

/// Форма S4.1 — стороны: взыскатель и должник (SPEC §3).
///
/// Обязательны оба ФИО, адрес для корреспонденции и адрес регистрации
/// должника: без них не собирается шапка заявления. Дата рождения должника
/// и фактический адрес — с «Не знаю»; дата проверяется только по формату
/// и «не позже сегодняшней». Телефон и почта формат не проверяют.
class PartiesForm extends Equatable implements IntakeStepForm<PartiesField> {
  const PartiesForm({
    this.creditorFullName = '',
    this.creditorAddress = '',
    this.creditorPhone = '',
    this.creditorEmail = '',
    this.debtorFullName = '',
    this.debtorBirthDate = '',
    this.isDebtorBirthDateUnknown = false,
    this.debtorAddressRegistration = '',
    this.debtorAddressActual = '',
    this.isDebtorAddressActualUnknown = false,
  });

  factory PartiesForm.fromDraft(PartiesDraft draft) => PartiesForm(
    creditorFullName: draft.creditorFullName ?? '',
    creditorAddress: draft.creditorAddress ?? '',
    // TODO(AG-0010): предзаполнение телефона и почты из профиля или `/me` —
    // источника пока нет, а `intake` от `auth` не зависит (docs/followups.md).
    creditorPhone: draft.creditorPhone ?? '',
    creditorEmail: draft.creditorEmail ?? '',
    debtorFullName: draft.debtorFullName ?? '',
    debtorBirthDate: switch (draft.debtorBirthDate) {
      FieldFilled(:final value) => DateInput.format(value),
      FieldEmpty() || FieldUnknown() => '',
    },
    isDebtorBirthDateUnknown: draft.debtorBirthDate.isUnknown,
    debtorAddressRegistration: draft.debtorAddressRegistration ?? '',
    debtorAddressActual: draft.debtorAddressActual.valueOrNull ?? '',
    isDebtorAddressActualUnknown: draft.debtorAddressActual.isUnknown,
  );

  final String creditorFullName;
  final String creditorAddress;
  final String creditorPhone;
  final String creditorEmail;
  final String debtorFullName;

  /// Как введено в поле `дд.мм.гггг`.
  final String debtorBirthDate;
  final bool isDebtorBirthDateUnknown;

  final String debtorAddressRegistration;
  final String debtorAddressActual;
  final bool isDebtorAddressActualUnknown;

  /// Текст поля — для контроллеров вида.
  String textOf(PartiesField field) => switch (field) {
    PartiesField.creditorFullName => creditorFullName,
    PartiesField.creditorAddress => creditorAddress,
    PartiesField.creditorPhone => creditorPhone,
    PartiesField.creditorEmail => creditorEmail,
    PartiesField.debtorFullName => debtorFullName,
    PartiesField.debtorBirthDate => debtorBirthDate,
    PartiesField.debtorAddressRegistration => debtorAddressRegistration,
    PartiesField.debtorAddressActual => debtorAddressActual,
  };

  /// Правка поля — как есть, без обрезки: её делает черновик.
  PartiesForm withText(PartiesField field, String value) => switch (field) {
    PartiesField.creditorFullName => copyWith(creditorFullName: value),
    PartiesField.creditorAddress => copyWith(creditorAddress: value),
    PartiesField.creditorPhone => copyWith(creditorPhone: value),
    PartiesField.creditorEmail => copyWith(creditorEmail: value),
    PartiesField.debtorFullName => copyWith(debtorFullName: value),
    PartiesField.debtorBirthDate => copyWith(debtorBirthDate: value),
    PartiesField.debtorAddressRegistration => copyWith(
      debtorAddressRegistration: value,
    ),
    PartiesField.debtorAddressActual => copyWith(debtorAddressActual: value),
  };

  bool isUnknown(PartiesField field) => switch (field) {
    PartiesField.debtorBirthDate => isDebtorBirthDateUnknown,
    PartiesField.debtorAddressActual => isDebtorAddressActualUnknown,
    _ => false,
  };

  /// «Не знаю» или «Ввести» у даты рождения и фактического адреса.
  /// «Не знаю» стирает введённое: поле показывает «Не знаю», а не текст.
  PartiesForm withUnknown(PartiesField field, {required bool isUnknown}) =>
      switch (field) {
        PartiesField.debtorBirthDate => copyWith(
          debtorBirthDate: isUnknown ? '' : debtorBirthDate,
          isDebtorBirthDateUnknown: isUnknown,
        ),
        PartiesField.debtorAddressActual => copyWith(
          debtorAddressActual: isUnknown ? '' : debtorAddressActual,
          isDebtorAddressActualUnknown: isUnknown,
        ),
        _ => this,
      };

  @override
  Map<PartiesField, IntakeError> validate({required DateTime today}) {
    final birthDateError = isDebtorBirthDateUnknown
        ? null
        : IntakeInput.dateError(debtorBirthDate, today: today);

    return {
      if (IntakeInput.isBlank(creditorFullName))
        PartiesField.creditorFullName: IntakeError.fullNameMissing,
      if (IntakeInput.isBlank(creditorAddress))
        PartiesField.creditorAddress: IntakeError.correspondenceAddressMissing,
      if (IntakeInput.isBlank(debtorFullName))
        PartiesField.debtorFullName: IntakeError.fullNameMissing,
      PartiesField.debtorBirthDate: ?birthDateError,
      if (IntakeInput.isBlank(debtorAddressRegistration))
        PartiesField.debtorAddressRegistration: IntakeError.neededForHeader,
    };
  }

  /// Черновик шага. Поля с «Не знаю» — три состояния (D44): «не знаю»,
  /// пусто, заполнено.
  PartiesDraft toDraft() => PartiesDraft(
    creditorFullName: IntakeInput.text(creditorFullName),
    creditorAddress: IntakeInput.text(creditorAddress),
    creditorPhone: IntakeInput.text(creditorPhone),
    creditorEmail: IntakeInput.text(creditorEmail),
    debtorFullName: IntakeInput.text(debtorFullName),
    debtorBirthDate: IntakeInput.dateValue(
      debtorBirthDate,
      isUnknown: isDebtorBirthDateUnknown,
    ),
    debtorAddressRegistration: IntakeInput.text(debtorAddressRegistration),
    debtorAddressActual: IntakeInput.textValue(
      debtorAddressActual,
      isUnknown: isDebtorAddressActualUnknown,
    ),
  );

  @override
  IntakeDraft applyTo(IntakeDraft draft) => draft.copyWith(parties: toDraft());

  PartiesForm copyWith({
    String? creditorFullName,
    String? creditorAddress,
    String? creditorPhone,
    String? creditorEmail,
    String? debtorFullName,
    String? debtorBirthDate,
    bool? isDebtorBirthDateUnknown,
    String? debtorAddressRegistration,
    String? debtorAddressActual,
    bool? isDebtorAddressActualUnknown,
  }) => PartiesForm(
    creditorFullName: creditorFullName ?? this.creditorFullName,
    creditorAddress: creditorAddress ?? this.creditorAddress,
    creditorPhone: creditorPhone ?? this.creditorPhone,
    creditorEmail: creditorEmail ?? this.creditorEmail,
    debtorFullName: debtorFullName ?? this.debtorFullName,
    debtorBirthDate: debtorBirthDate ?? this.debtorBirthDate,
    isDebtorBirthDateUnknown:
        isDebtorBirthDateUnknown ?? this.isDebtorBirthDateUnknown,
    debtorAddressRegistration:
        debtorAddressRegistration ?? this.debtorAddressRegistration,
    debtorAddressActual: debtorAddressActual ?? this.debtorAddressActual,
    isDebtorAddressActualUnknown:
        isDebtorAddressActualUnknown ?? this.isDebtorAddressActualUnknown,
  );

  @override
  List<Object?> get props => [
    creditorFullName,
    creditorAddress,
    creditorPhone,
    creditorEmail,
    debtorFullName,
    debtorBirthDate,
    isDebtorBirthDateUnknown,
    debtorAddressRegistration,
    debtorAddressActual,
    isDebtorAddressActualUnknown,
  ];
}
