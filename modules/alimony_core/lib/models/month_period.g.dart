// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'month_period.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MonthPeriod _$MonthPeriodFromJson(Map<String, dynamic> json) => MonthPeriod(
  fromMonth: const YearMonthJson().fromJson(json['from_month'] as String),
  toMonth: const YearMonthNullableJson().fromJson(json['to_month'] as String?),
);

Map<String, dynamic> _$MonthPeriodToJson(MonthPeriod instance) =>
    <String, dynamic>{
      'from_month': const YearMonthJson().toJson(instance.fromMonth),
      'to_month': const YearMonthNullableJson().toJson(instance.toMonth),
    };
