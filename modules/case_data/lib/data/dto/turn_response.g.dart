// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'turn_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TurnResponse _$TurnResponseFromJson(Map<String, dynamic> json) => TurnResponse(
  id: json['id'] as String,
  caseId: json['case_id'] as String,
  status: TurnStatus.fromWire(json['status']),
  input: json['input'] as Map<String, dynamic>,
  createdAt: DateTime.parse(json['created_at'] as String),
  completedAt: json['completed_at'] == null
      ? null
      : DateTime.parse(json['completed_at'] as String),
  stage: $enumDecodeNullable(
    _$TurnStageEnumMap,
    json['stage'],
    unknownValue: TurnStage.unknown,
  ),
  failure: json['failure'] == null
      ? null
      : TurnFailureResponse.fromJson(json['failure'] as Map<String, dynamic>),
  result: json['result'] as Map<String, dynamic>?,
);

const _$TurnStageEnumMap = {
  TurnStage.received: 'received',
  TurnStage.analyzing: 'analyzing',
  TurnStage.validating: 'validating',
  TurnStage.unknown: 'unknown',
};

TurnFailureResponse _$TurnFailureResponseFromJson(Map<String, dynamic> json) =>
    TurnFailureResponse(
      code: $enumDecode(
        _$TurnFailureCodeEnumMap,
        json['code'],
        unknownValue: TurnFailureCode.unknown,
      ),
    );

const _$TurnFailureCodeEnumMap = {
  TurnFailureCode.validationFailed: 'validation_failed',
  TurnFailureCode.modelUnavailable: 'model_unavailable',
  TurnFailureCode.timeout: 'timeout',
  TurnFailureCode.internalError: 'internal_error',
  TurnFailureCode.unknown: 'unknown',
};
