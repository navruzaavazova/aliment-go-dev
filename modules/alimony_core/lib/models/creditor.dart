import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'creditor.g.dart';

/// Взыскатель — шапка любого документа (`Facts.creditor`), шаг S4.1.
///
/// Всё здесь — ПДн (`x-pii: true`): в модель эти поля не уходят никогда,
/// путь к модели один — `Pseudonymizer.compact` (CLAUDE.md, запрет 2).
/// Паспорт, СНИЛС, ИНН и банковские реквизиты анкета не спрашивает: они нужны
/// одному документу и запрашиваются на S9 (⏳ Q9), поэтому их тут нет.
@JsonSerializable(fieldRename: FieldRename.snake)
class Creditor extends Equatable {
  const Creditor({this.fullName, this.address, this.phone, this.email});

  factory Creditor.fromJson(Map<String, dynamic> json) =>
      _$CreditorFromJson(json);

  final String? fullName;

  /// Адрес для корреспонденции — сюда придёт ответ пристава.
  final String? address;
  final String? phone;
  final String? email;

  Map<String, dynamic> toJson() => _$CreditorToJson(this);

  @override
  List<Object?> get props => [fullName, address, phone, email];
}
