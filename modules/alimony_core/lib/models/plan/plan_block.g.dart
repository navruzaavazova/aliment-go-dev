// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plan_block.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PlanBlock _$PlanBlockFromJson(Map<String, dynamic> json) => PlanBlock(
  blockId: json['block_id'] as String,
  state: $enumDecode(
    _$BlockStateEnumMap,
    json['state'],
    unknownValue: BlockState.unknown,
  ),
  reasonCode: json['reason_code'] as String?,
);

Map<String, dynamic> _$PlanBlockToJson(PlanBlock instance) => <String, dynamic>{
  'block_id': instance.blockId,
  'state': _$BlockStateEnumMap[instance.state]!,
  'reason_code': instance.reasonCode,
};

const _$BlockStateEnumMap = {
  BlockState.inPlan: 'in_plan',
  BlockState.closed: 'closed',
  BlockState.unknown: 'unknown',
};
