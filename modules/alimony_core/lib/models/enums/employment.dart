import 'package:json_annotation/json_annotation.dart';

part 'employment.g.dart';

/// Чем занимается должник (`Facts.debtor_profile.employment`), шаг S4.6.
///
/// Выбор одиночный: «работает» и «пенсионер» разом — отдельное значение
/// [officialAndPension] (правило клиента 12, D64).
@JsonEnum(alwaysCreate: true)
enum Employment {
  /// Работает официально.
  @JsonValue('official')
  official,

  /// Работает неофициально.
  @JsonValue('unofficial')
  unofficial,

  /// Пенсионер.
  @JsonValue('pension')
  pension,

  /// Работает официально и получает пенсию.
  @JsonValue('official_and_pension')
  officialAndPension,

  /// Есть в контракте, анкета его не предлагает: в списке клиента его нет.
  @JsonValue('disabled')
  disabled,

  /// Не работает.
  @JsonValue('unemployed')
  unemployed,

  /// Скрывает доход.
  @JsonValue('hidden_income')
  hiddenIncome,

  /// Доменное «не знаю» — и запасное значение для неизвестного контракту (D15).
  @JsonValue('unknown')
  unknown;

  /// Значение контракта. `unknown` здесь — доменное значение, оно уходит
  /// на сервер как есть.
  String? get wireValue => _$EmploymentEnumMap[this];
}
