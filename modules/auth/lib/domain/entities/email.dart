import 'package:equatable/equatable.dart';

/// Почта аккаунта — единственная форма адреса в модуле.
///
/// Нормализуется так же, как на сервере (`openapi.yaml`, схема `Email`):
/// trim и нижний регистр. Проверка — «есть @ и домен» (SPEC §5: «в нём нет
/// символа @ или домена»), длина — не больше [maxLength].
///
/// Почта — персональные данные (`x-pii`): в модель не уходит (её нет
/// в `facts`), в `toString` — маска.
class Email extends Equatable {
  const Email._(this.value);

  /// Из ввода пользователя. `null` — адрес не распознан.
  static Email? tryParse(String input) {
    final normalized = normalize(input);

    return isValid(normalized) ? Email._(normalized) : null;
  }

  /// Потолок длины адреса — RFC 5321, он же `maxLength` в контракте.
  static const int maxLength = 254;

  /// Одна `@`, непустая часть до неё, домен с точкой, без пробелов.
  static final RegExp _pattern = RegExp(r'^[^\s@]+@[^\s@.]+(\.[^\s@.]+)+$');

  /// Адрес в той форме, в какой его сравнивает сервер.
  final String value;

  /// Форма, в которой адрес сравнивается: без пробелов по краям, строчными.
  static String normalize(String input) => input.trim().toLowerCase();

  /// Распознаётся ли [input] как адрес — после [normalize].
  static bool isValid(String input) {
    final normalized = normalize(input);

    return normalized.length <= maxLength && _pattern.hasMatch(normalized);
  }

  /// `m***@mail.ru` — форма для логов.
  String get masked {
    final at = value.indexOf('@');

    return '${value.substring(0, 1)}***${value.substring(at)}';
  }

  @override
  List<Object?> get props => <Object?>[value];

  /// В `toString` — маска: объект может попасть в лог целиком.
  @override
  String toString() => 'Email($masked)';
}
