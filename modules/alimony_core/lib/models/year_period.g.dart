// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'year_period.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

YearPeriod _$YearPeriodFromJson(Map<String, dynamic> json) => YearPeriod(
  fromYear: (json['from_year'] as num).toInt(),
  toYear: (json['to_year'] as num?)?.toInt(),
);

Map<String, dynamic> _$YearPeriodToJson(YearPeriod instance) =>
    <String, dynamic>{
      'from_year': instance.fromYear,
      'to_year': instance.toYear,
    };
