import 'package:json_annotation/json_annotation.dart';

part 'document_on_hand.g.dart';

/// Документ из материалов исполнительного производства на руках
/// (`Facts.bailiff_work.documents_on_hand[]`), шаг S4.6.
@JsonEnum(alwaysCreate: true)
enum DocumentOnHand {
  /// Постановление о возбуждении ИП.
  @JsonValue('opening_order')
  openingOrder,

  /// Расчёт задолженности.
  @JsonValue('debt_calc')
  debtCalc,

  /// Постановления об отказе.
  @JsonValue('refusals')
  refusals,

  /// Жалобы и ответы на них.
  @JsonValue('complaints_and_replies')
  complaintsAndReplies,
  @JsonValue('other')
  other,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown;

  /// Значение контракта или `null`, если его в контракте нет.
  String? get wireValue =>
      this == DocumentOnHand.unknown ? null : _$DocumentOnHandEnumMap[this];
}
