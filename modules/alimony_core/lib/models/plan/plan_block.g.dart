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
  warnings:
      (json['warnings'] as List<dynamic>?)
          ?.map((e) => PlanWarning.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Map<String, dynamic> _$PlanBlockToJson(PlanBlock instance) => <String, dynamic>{
  'block_id': instance.blockId,
  'state': _$BlockStateEnumMap[instance.state]!,
  'reason_code': instance.reasonCode,
  'warnings': instance.warnings.map((e) => e.toJson()).toList(),
};

const _$BlockStateEnumMap = {
  BlockState.inPlan: 'in_plan',
  BlockState.closed: 'closed',
  BlockState.unknown: 'unknown',
};
