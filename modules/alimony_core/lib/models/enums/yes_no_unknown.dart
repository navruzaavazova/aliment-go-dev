import 'package:json_annotation/json_annotation.dart';

/// Тройка «да · нет · не знаю» (`YesNoUnknown` контракта).
///
/// От `null` отличается: `null` — поле вообще без ответа, `unknown` — человек
/// ответил «не знаю» кнопкой (S4.4, постановление о расчёте).
enum YesNoUnknown {
  @JsonValue('yes')
  yes,
  @JsonValue('no')
  no,

  /// Доменное «не знаю» — и запасное значение для неизвестного контракту (D15).
  @JsonValue('unknown')
  unknown,
}
