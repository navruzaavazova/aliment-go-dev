import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:intake/json/field_value_json.dart';
import 'package:json_annotation/json_annotation.dart';

part 'parties_draft.g.dart';

/// Шаг S4.1 — стороны: взыскатель и должник.
///
/// Обязательны оба ФИО, адрес для корреспонденции и адрес регистрации
/// должника: без них не собирается шапка заявления. Телефон и почта
/// по SPEC предзаполняются из аккаунта, но источника пока нет — поля
/// пустые (AG-0010); в шапку идёт то, что здесь.
///
/// Паспорта, СНИЛС, ИНН и реквизитов в анкете нет: они нужны одному документу
/// и запрашиваются на S9 (⏳ Q9).
@JsonSerializable(fieldRename: FieldRename.snake)
class PartiesDraft extends Equatable {
  const PartiesDraft({
    this.creditorFullName,
    this.creditorAddress,
    this.creditorPhone,
    this.creditorEmail,
    this.debtorFullName,
    this.debtorBirthDate = const FieldEmpty(),
    this.debtorAddressRegistration,
    this.debtorAddressActual = const FieldEmpty(),
  });

  factory PartiesDraft.fromJson(Map<String, dynamic> json) =>
      _$PartiesDraftFromJson(json);

  final String? creditorFullName;
  final String? creditorAddress;
  final String? creditorPhone;
  final String? creditorEmail;
  final String? debtorFullName;

  /// Нужна приставу для идентификации; её может не быть — это не ошибка.
  @FieldValueDateJson()
  final FieldValue<DateTime> debtorBirthDate;

  final String? debtorAddressRegistration;

  /// Единственное необязательное строковое поле шага — с «Не знаю».
  @FieldValueStringJson()
  final FieldValue<String> debtorAddressActual;

  Map<String, dynamic> toJson() => _$PartiesDraftToJson(this);

  @override
  List<Object?> get props => [
    creditorFullName,
    creditorAddress,
    creditorPhone,
    creditorEmail,
    debtorFullName,
    debtorBirthDate,
    debtorAddressRegistration,
    debtorAddressActual,
  ];
}
