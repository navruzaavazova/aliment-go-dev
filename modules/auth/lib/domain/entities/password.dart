import 'package:auth/domain/entities/password_rules.dart';
import 'package:equatable/equatable.dart';

/// Пароль, как его ввёл пользователь.
///
/// Обёртка, а не строка, ради [toString]: пароль лежит в стейте блока,
/// в параметрах юзкейса и попадает в сообщения mocktail, а `Equatable`
/// в debug печатает все поля. Пароль не кэшируется и не логируется (SPEC §6),
/// поэтому наружу — только «есть / нет».
class Password extends Equatable {
  const Password(this.value);

  static const Password empty = Password('');

  final String value;

  bool get isEmpty => value.isEmpty;

  /// Что из правил регистрации выполнено ([PasswordRules]).
  PasswordCheck get check => PasswordRules.check(value);

  @override
  List<Object?> get props => <Object?>[value];

  @override
  String toString() => 'Password(${isEmpty ? '-' : '***'})';
}
