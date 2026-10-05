import 'package:json_annotation/json_annotation.dart';

part 'refusal_kind.g.dart';

/// Вид отказа по подаче (`Facts.submissions[].refusal_kind`), S4.5b.
///
/// Различается только у документов по 5.35.1 КоАП и 157 УК: от вида зависит,
/// куда жаловаться (D59). У остальных подач и при ответе не `refusal` —
/// `null`.
@JsonEnum(alwaysCreate: true)
enum RefusalKind {
  /// Немотивированный отказ — жалоба по линии ФССП.
  @JsonValue('unmotivated')
  unmotivated,

  /// Мотивированное определение — обжалование в районном суде.
  @JsonValue('motivated')
  motivated,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown;

  /// Значение контракта или `null`, если его в контракте нет.
  ///
  /// Карта — сгенерированная, руками значения не дублируются: разойтись
  /// с `@JsonValue` им негде.
  String? get wireValue =>
      this == RefusalKind.unknown ? null : _$RefusalKindEnumMap[this];
}
