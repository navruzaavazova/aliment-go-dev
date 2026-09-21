import 'package:alimony_core/json/date_only_json.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'debtor.g.dart';

/// Должник (`Facts.debtor`), шаг S4.1. Всё здесь — ПДн.
///
/// Ветки, которых анкета не касается (работодатель, ИНН, СНИЛС, контакты,
/// известные адреса), в модели нет — они появятся в своих задачах.
@JsonSerializable(fieldRename: FieldRename.snake)
class Debtor extends Equatable {
  const Debtor({
    this.fullName,
    this.birthDate,
    this.addressRegistration,
    this.addressActual,
  });

  factory Debtor.fromJson(Map<String, dynamic> json) => _$DebtorFromJson(json);

  final String? fullName;

  /// Дата рождения нужна приставу для идентификации; её может не быть —
  /// это не ошибка (S4.1).
  @DateOnlyNullableJson()
  final DateTime? birthDate;

  final String? addressRegistration;

  /// Фактический адрес — необязательное поле с «Не знаю» на экране.
  final String? addressActual;

  Map<String, dynamic> toJson() => _$DebtorToJson(this);

  @override
  List<Object?> get props => [
    fullName,
    birthDate,
    addressRegistration,
    addressActual,
  ];
}
