// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'facts.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Facts _$FactsFromJson(Map<String, dynamic> json) => Facts(
  schemaVersion:
      (json['schema_version'] as num?)?.toInt() ?? currentFactsSchemaVersion,
  creditor: json['creditor'] == null
      ? null
      : Creditor.fromJson(json['creditor'] as Map<String, dynamic>),
  debtor: json['debtor'] == null
      ? null
      : Debtor.fromJson(json['debtor'] as Map<String, dynamic>),
  children:
      (json['children'] as List<dynamic>?)
          ?.map((e) => Child.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  writ: json['writ'] == null
      ? null
      : Writ.fromJson(json['writ'] as Map<String, dynamic>),
  alimony: json['alimony'] == null
      ? null
      : Alimony.fromJson(json['alimony'] as Map<String, dynamic>),
  enforcement: json['enforcement'] == null
      ? null
      : Enforcement.fromJson(json['enforcement'] as Map<String, dynamic>),
  debt: json['debt'] == null
      ? null
      : Debt.fromJson(json['debt'] as Map<String, dynamic>),
  liability: json['liability'] == null
      ? null
      : Liability.fromJson(json['liability'] as Map<String, dynamic>),
  debtorProfile: json['debtor_profile'] == null
      ? null
      : DebtorProfile.fromJson(json['debtor_profile'] as Map<String, dynamic>),
  bailiffWork: json['bailiff_work'] == null
      ? null
      : BailiffWork.fromJson(json['bailiff_work'] as Map<String, dynamic>),
  submissions:
      (json['submissions'] as List<dynamic>?)
          ?.map((e) => Submission.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  situation: json['situation'] == null
      ? null
      : Situation.fromJson(json['situation'] as Map<String, dynamic>),
);

Map<String, dynamic> _$FactsToJson(Facts instance) => <String, dynamic>{
  'schema_version': instance.schemaVersion,
  'creditor': instance.creditor?.toJson(),
  'debtor': instance.debtor?.toJson(),
  'children': instance.children.map((e) => e.toJson()).toList(),
  'writ': instance.writ?.toJson(),
  'alimony': instance.alimony?.toJson(),
  'enforcement': instance.enforcement?.toJson(),
  'debt': instance.debt?.toJson(),
  'liability': instance.liability?.toJson(),
  'debtor_profile': instance.debtorProfile?.toJson(),
  'bailiff_work': instance.bailiffWork?.toJson(),
  'submissions': instance.submissions.map((e) => e.toJson()).toList(),
  'situation': instance.situation?.toJson(),
};
