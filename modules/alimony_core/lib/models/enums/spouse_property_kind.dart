import 'package:json_annotation/json_annotation.dart';

part 'spouse_property_kind.g.dart';

/// Вид имущества на супругу должника
/// (`Facts.debtor_profile.spouse_property_kinds[]`), шаг S4.6. Список —
/// клиента (ответ 4 от 11.10.2026).
@JsonEnum(alwaysCreate: true)
enum SpousePropertyKind {
  @JsonValue('car')
  car,
  @JsonValue('apartment')
  apartment,
  @JsonValue('house')
  house,

  /// Земельный участок.
  @JsonValue('land')
  land,

  /// Дачный дом.
  @JsonValue('dacha')
  dacha,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown;

  /// Значение контракта или `null`, если его в контракте нет.
  String? get wireValue => this == SpousePropertyKind.unknown
      ? null
      : _$SpousePropertyKindEnumMap[this];
}
