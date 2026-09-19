import 'package:equatable/equatable.dart';

/// Правила пароля регистрации — те же, что в контракте (`openapi.yaml`,
/// схема `Password`): от [minLength] до [maxLength] символов, хотя бы одна
/// цифра, символы любые, в том числе кириллица. Заглавная желательна,
/// но не обязательна.
///
/// При входе правила не проверяются: там важна только пара почта/пароль.
abstract final class PasswordRules {
  static const int minLength = 8;
  static const int maxLength = 128;

  /// `\d`, как в `pattern` контракта: цифры 0–9.
  static final RegExp _digit = RegExp(r'\d');

  /// Что из правил выполнено для [password].
  static PasswordCheck check(String password) {
    // Символы, а не UTF-16-единицы: так длину считает и JSON Schema.
    final length = password.runes.length;

    return PasswordCheck(
      hasMinLength: length >= minLength,
      fitsMaxLength: length <= maxLength,
      hasDigit: _digit.hasMatch(password),
      // Заглавная — любая буква, у которой есть строчная пара.
      hasCapital: password != password.toLowerCase(),
    );
  }
}

/// Итог проверки пароля по [PasswordRules].
class PasswordCheck extends Equatable {
  const PasswordCheck({
    required this.hasMinLength,
    required this.fitsMaxLength,
    required this.hasDigit,
    required this.hasCapital,
  });

  static const PasswordCheck empty = PasswordCheck(
    hasMinLength: false,
    fitsMaxLength: true,
    hasDigit: false,
    hasCapital: false,
  );

  final bool hasMinLength;
  final bool fitsMaxLength;
  final bool hasDigit;

  /// Желательное правило: на [isAcceptable] не влияет.
  final bool hasCapital;

  /// Пароль примет сервер: обязательные правила выполнены.
  bool get isAcceptable => hasMinLength && fitsMaxLength && hasDigit;

  @override
  List<Object?> get props => <Object?>[
    hasMinLength,
    fitsMaxLength,
    hasDigit,
    hasCapital,
  ];
}
