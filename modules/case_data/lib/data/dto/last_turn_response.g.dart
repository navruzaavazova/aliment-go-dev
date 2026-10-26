// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'last_turn_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LastTurnResponse _$LastTurnResponseFromJson(Map<String, dynamic> json) =>
    LastTurnResponse(
      turnId: json['turn_id'] as String,
      status: TurnStatus.fromWire(json['status']),
    );
