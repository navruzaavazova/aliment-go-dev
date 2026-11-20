import 'package:alimony_core/models/enums/block_state.dart';
import 'package:alimony_core/models/plan/plan_warning.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'plan_block.g.dart';

/// Спецблок, которого коснулся план (`Plan.blocks[]`, D74).
@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class PlanBlock extends Equatable {
  const PlanBlock({
    required this.blockId,
    required this.state,
    this.reasonCode,
    this.warnings = const [],
  });

  factory PlanBlock.fromJson(Map<String, dynamic> json) =>
      _$PlanBlockFromJson(json);

  /// Id блока из `QuestionBank.blocks[]`.
  final String blockId;

  @JsonKey(unknownEnumValue: BlockState.unknown)
  final BlockState state;

  /// Только при [BlockState.closed]: код из `closed_reasons` блока в банке.
  /// Текст причины — клиента из банка, а не модели (запрет 3).
  final String? reasonCode;

  /// Предупреждения блока вверху его раздела на S8 (AG-0047, D83): код
  /// из `notes` блока в банке (`pretrial_not_passed`), текст — клиента
  /// из банка. Нет ключа (старые версии плана) — пусто.
  final List<PlanWarning> warnings;

  Map<String, dynamic> toJson() => _$PlanBlockToJson(this);

  @override
  List<Object?> get props => [blockId, state, reasonCode, warnings];
}
