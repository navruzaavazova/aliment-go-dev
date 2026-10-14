// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'liability.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Liability _$LiabilityFromJson(Map<String, dynamic> json) => Liability(
  administrative: json['administrative'] == null
      ? null
      : AdministrativeLiability.fromJson(
          json['administrative'] as Map<String, dynamic>,
        ),
  criminal: json['criminal'] == null
      ? null
      : CriminalLiability.fromJson(json['criminal'] as Map<String, dynamic>),
);

Map<String, dynamic> _$LiabilityToJson(Liability instance) => <String, dynamic>{
  'administrative': instance.administrative?.toJson(),
  'criminal': instance.criminal?.toJson(),
};

AdministrativeLiability _$AdministrativeLiabilityFromJson(
  Map<String, dynamic> json,
) => AdministrativeLiability(
  status: $enumDecodeNullable(
    _$YesNoUnknownEnumMap,
    json['status'],
    unknownValue: YesNoUnknown.unknown,
  ),
  date: const DateOnlyNullableJson().fromJson(json['date'] as String?),
  worksServed: $enumDecodeNullable(
    _$WorksServedEnumMap,
    json['works_served'],
    unknownValue: WorksServed.unknown,
  ),
);

Map<String, dynamic> _$AdministrativeLiabilityToJson(
  AdministrativeLiability instance,
) => <String, dynamic>{
  'status': _$YesNoUnknownEnumMap[instance.status],
  'date': const DateOnlyNullableJson().toJson(instance.date),
  'works_served': _$WorksServedEnumMap[instance.worksServed],
};

const _$YesNoUnknownEnumMap = {
  YesNoUnknown.yes: 'yes',
  YesNoUnknown.no: 'no',
  YesNoUnknown.unknown: 'unknown',
};

const _$WorksServedEnumMap = {
  WorksServed.yes: 'yes',
  WorksServed.no: 'no',
  WorksServed.partial: 'partial',
  WorksServed.notAssigned: 'not_assigned',
  WorksServed.unknown: 'unknown',
};

CriminalLiability _$CriminalLiabilityFromJson(Map<String, dynamic> json) =>
    CriminalLiability(
      status: $enumDecodeNullable(
        _$YesNoUnknownEnumMap,
        json['status'],
        unknownValue: YesNoUnknown.unknown,
      ),
    );

Map<String, dynamic> _$CriminalLiabilityToJson(CriminalLiability instance) =>
    <String, dynamic>{'status': _$YesNoUnknownEnumMap[instance.status]};
