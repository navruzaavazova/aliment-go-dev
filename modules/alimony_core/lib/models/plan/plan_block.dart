import 'package:alimony_core/models/enums/block_state.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'plan_block.g.dart';

/// Спецблок, которого коснулся план (`Plan.blocks[]`, D74).
@JsonSerializable(fieldRename: FieldRename.snake)
class PlanBlock extends Equatable {
  const PlanBlock({
    required this.blockId,
    required this.state,
    this.reasonCode,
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

  Map<String, dynamic> toJson() => _$PlanBlockToJson(this);

  @override
  List<Object?> get props => [blockId, state, reasonCode];
}
