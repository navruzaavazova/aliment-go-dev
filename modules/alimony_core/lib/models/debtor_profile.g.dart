// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'debtor_profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DebtorProfile _$DebtorProfileFromJson(Map<String, dynamic> json) =>
    DebtorProfile(
      wanted: $enumDecodeNullable(
        _$YesNoUnknownEnumMap,
        json['wanted'],
        unknownValue: YesNoUnknown.unknown,
      ),
      hidingSigns: $enumDecodeNullable(
        _$HidingSignsEnumMap,
        json['hiding_signs'],
        unknownValue: HidingSigns.unknown,
      ),
      employment: $enumDecodeNullable(
        _$EmploymentEnumMap,
        json['employment'],
        unknownValue: Employment.unknown,
      ),
      hasProperty: $enumDecodeNullable(
        _$HasPropertyEnumMap,
        json['has_property'],
        unknownValue: HasProperty.unknown,
      ),
      newMarriage: $enumDecodeNullable(
        _$YesNoUnknownEnumMap,
        json['new_marriage'],
        unknownValue: YesNoUnknown.unknown,
      ),
      spouseProperty: $enumDecodeNullable(
        _$YesNoUnknownEnumMap,
        json['spouse_property'],
        unknownValue: YesNoUnknown.unknown,
      ),
      spousePropertyKinds: (json['spouse_property_kinds'] as List<dynamic>?)
          ?.map(
            (e) => $enumDecode(
              _$SpousePropertyKindEnumMap,
              e,
              unknownValue: SpousePropertyKind.unknown,
            ),
          )
          .toList(),
      drivesCar: $enumDecodeNullable(
        _$YesNoUnknownEnumMap,
        json['drives_car'],
        unknownValue: YesNoUnknown.unknown,
      ),
      knownInfo: json['known_info'] as String?,
    );

Map<String, dynamic> _$DebtorProfileToJson(DebtorProfile instance) =>
    <String, dynamic>{
      'wanted': _$YesNoUnknownEnumMap[instance.wanted],
      'hiding_signs': _$HidingSignsEnumMap[instance.hidingSigns],
      'employment': _$EmploymentEnumMap[instance.employment],
      'has_property': _$HasPropertyEnumMap[instance.hasProperty],
      'new_marriage': _$YesNoUnknownEnumMap[instance.newMarriage],
      'spouse_property': _$YesNoUnknownEnumMap[instance.spouseProperty],
      'spouse_property_kinds': instance.spousePropertyKinds
          ?.map((e) => _$SpousePropertyKindEnumMap[e]!)
          .toList(),
      'drives_car': _$YesNoUnknownEnumMap[instance.drivesCar],
      'known_info': instance.knownInfo,
    };

const _$YesNoUnknownEnumMap = {
  YesNoUnknown.yes: 'yes',
  YesNoUnknown.no: 'no',
  YesNoUnknown.unknown: 'unknown',
};

const _$HidingSignsEnumMap = {
  HidingSigns.bailiffSaysMissing: 'bailiff_says_missing',
  HidingSigns.selfHiding: 'self_hiding',
  HidingSigns.notAppearing: 'not_appearing',
  HidingSigns.no: 'no',
  HidingSigns.unknown: 'unknown',
};

const _$EmploymentEnumMap = {
  Employment.official: 'official',
  Employment.unofficial: 'unofficial',
  Employment.pension: 'pension',
  Employment.officialAndPension: 'official_and_pension',
  Employment.disabled: 'disabled',
  Employment.unemployed: 'unemployed',
  Employment.hiddenIncome: 'hidden_income',
  Employment.unknown: 'unknown',
};

const _$HasPropertyEnumMap = {
  HasProperty.movable: 'movable',
  HasProperty.real: 'real',
  HasProperty.both: 'both',
  HasProperty.no: 'no',
  HasProperty.unknown: 'unknown',
};

const _$SpousePropertyKindEnumMap = {
  SpousePropertyKind.car: 'car',
  SpousePropertyKind.apartment: 'apartment',
  SpousePropertyKind.house: 'house',
  SpousePropertyKind.land: 'land',
  SpousePropertyKind.dacha: 'dacha',
  SpousePropertyKind.unknown: 'unknown',
};
