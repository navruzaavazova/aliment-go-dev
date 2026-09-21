import 'package:json_annotation/json_annotation.dart';

part 'writ_type.g.dart';

/// Вид исполнительного документа (`Facts.writ.type`).
///
/// Сколько значений нужно на самом деле и как они называются — ⏳ Q28: на экране
/// S4.3 «Исполнительный лист» и «Судебный приказ», в схеме — решение и приказ,
/// и это разные документы. Enum повторяет контракт как есть; юридическую логику
/// не додумываем (CLAUDE.md, запрет 9), подписи даёт экран.
@JsonEnum(alwaysCreate: true)
enum WritType {
  @JsonValue('court_decision')
  courtDecision,
  @JsonValue('court_order')
  courtOrder,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown;

  /// Значение контракта или `null`, если его в контракте нет.
  ///
  /// Карта — сгенерированная, руками значения не дублируются: разойтись
  /// с `@JsonValue` им негде.
  String? get wireValue =>
      this == WritType.unknown ? null : _$WritTypeEnumMap[this];
}
