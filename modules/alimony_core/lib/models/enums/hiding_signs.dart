import 'package:json_annotation/json_annotation.dart';

part 'hiding_signs.g.dart';

/// Признаки, что должник скрывается (`Facts.debtor_profile.hiding_signs`),
/// шаг S4.6 — при розыске «нет» или «не знаю».
@JsonEnum(alwaysCreate: true)
enum HidingSigns {
  /// Пристав не может его найти.
  @JsonValue('bailiff_says_missing')
  bailiffSaysMissing,

  /// Скрывается сам.
  @JsonValue('self_hiding')
  selfHiding,

  /// Не приходит в отдел, не привлекается к ответственности — вариант блока
  /// «Розыск» (D74); S4.6 его не предлагает.
  @JsonValue('not_appearing')
  notAppearing,
  @JsonValue('no')
  no,

  /// Доменное «не знаю» — и запасное значение для неизвестного контракту (D15).
  @JsonValue('unknown')
  unknown;

  /// Значение контракта. `unknown` здесь — доменное значение, оно уходит
  /// на сервер как есть.
  String? get wireValue => _$HidingSignsEnumMap[this];
}
