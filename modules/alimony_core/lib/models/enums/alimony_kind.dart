import 'package:json_annotation/json_annotation.dart';

part 'alimony_kind.g.dart';

/// Вид назначения алиментов (`Facts.alimony.kind`), S4.3.
@JsonEnum(alwaysCreate: true)
enum AlimonyKind {
  /// В долях от дохода — размер в `Alimony.share`.
  @JsonValue('share')
  share,

  /// В твёрдой сумме — `Alimony.fixedAmount` и `Alimony.fixedSince`.
  @JsonValue('fixed')
  fixed,

  /// Смешанно. Какой из вариантов `mixed_variant` собирает экран — ⏳ Q29;
  /// анкета это поле не заполняет.
  @JsonValue('mixed')
  mixed,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown;

  /// Значение контракта или `null`, если его в контракте нет.
  ///
  /// Карта — сгенерированная, руками значения не дублируются: разойтись
  /// с `@JsonValue` им негде.
  String? get wireValue =>
      this == AlimonyKind.unknown ? null : _$AlimonyKindEnumMap[this];
}
