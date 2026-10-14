import 'package:json_annotation/json_annotation.dart';

part 'response_doc_kind.g.dart';

/// Вид документа ответа пристава (`Facts.submissions[].response_doc_kind`),
/// S4.5b (D65, ответ клиента 10).
///
/// Только при отписке и отказе, иначе `null`. Справка и уведомление —
/// отдельные виды документа, а не виды `response`: ответ ведёт треки
/// и сроки (D63). Уходит в модель — ПДн в нём нет.
@JsonEnum(alwaysCreate: true)
enum ResponseDocKind {
  /// Постановление — «Постановление № … от … — отказ в …».
  @JsonValue('ruling')
  ruling,

  /// Справка — «Справка от … — …».
  @JsonValue('certificate')
  certificate,

  /// Уведомление — «Уведомление от … — …».
  @JsonValue('notice')
  notice,

  /// Иной ответ.
  @JsonValue('other')
  other,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown;

  /// Значение контракта или `null`, если его в контракте нет.
  ///
  /// Карта — сгенерированная, руками значения не дублируются: разойтись
  /// с `@JsonValue` им негде.
  String? get wireValue =>
      this == ResponseDocKind.unknown ? null : _$ResponseDocKindEnumMap[this];
}
