// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'period.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Period _$PeriodFromJson(Map<String, dynamic> json) => Period(
  from: const DateOnlyJson().fromJson(json['from'] as String),
  to: const DateOnlyNullableJson().fromJson(json['to'] as String?),
);

Map<String, dynamic> _$PeriodToJson(Period instance) => <String, dynamic>{
  'from': const DateOnlyJson().toJson(instance.from),
  'to': const DateOnlyNullableJson().toJson(instance.to),
};
