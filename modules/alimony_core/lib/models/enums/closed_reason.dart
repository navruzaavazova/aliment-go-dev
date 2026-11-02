import 'package:json_annotation/json_annotation.dart';

part 'closed_reason.g.dart';

/// Основание окончания производства (`Facts.enforcement.closed_reason`),
/// S4.4 при «окончено» (AG-0034, D73).
@JsonEnum(alwaysCreate: true)
enum ClosedReason {
  /// Фактическое исполнение.
  @JsonValue('actual_execution')
  actualExecution,

  /// Документы направлены для удержания на работу.
  @JsonValue('sent_to_employer')
  sentToEmployer,

  /// Невозможность взыскания.
  @JsonValue('impossible')
  impossible,

  /// Доменное «не знаю» — и запасное значение для неизвестного контракту (D15).
  @JsonValue('unknown')
  unknown;

  /// Значение контракта. `unknown` здесь — доменное значение, оно уходит
  /// на сервер как есть.
  String? get wireValue => _$ClosedReasonEnumMap[this];
}
