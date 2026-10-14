import 'package:json_annotation/json_annotation.dart';

part 'response_essence.g.dart';

/// Суть ответа пристава (`Facts.submissions[].response_essence`), S4.5b
/// (D65) — список клиента 🔒 (ответ 10), порядок — его.
///
/// Только при отписке и отказе, иначе `null`. [other] — свой текст
/// в `response_essence_text`, он в модель не уходит; сам enum уходит.
@JsonEnum(alwaysCreate: true)
enum ResponseEssence {
  /// Отказ в расчёте задолженности.
  @JsonValue('refuse_debt_calc')
  refuseDebtCalc,

  /// Отказ в аресте счетов.
  @JsonValue('refuse_account_arrest')
  refuseAccountArrest,

  /// Отказ в ограничении специального права.
  @JsonValue('refuse_special_right_limit')
  refuseSpecialRightLimit,

  /// Отказ в проверке бухгалтерии.
  @JsonValue('refuse_accounting_check')
  refuseAccountingCheck,

  /// Отказ в выходе по адресу.
  @JsonValue('refuse_address_visit')
  refuseAddressVisit,

  /// Отказ в розыске.
  @JsonValue('refuse_search')
  refuseSearch,

  /// Отказ в привлечении к административной ответственности.
  @JsonValue('refuse_admin_liability')
  refuseAdminLiability,

  /// Иное — текст в `response_essence_text`.
  @JsonValue('other')
  other,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown;

  /// Значение контракта или `null`, если его в контракте нет.
  ///
  /// Карта — сгенерированная, руками значения не дублируются: разойтись
  /// с `@JsonValue` им негде.
  String? get wireValue =>
      this == ResponseEssence.unknown ? null : _$ResponseEssenceEnumMap[this];
}
