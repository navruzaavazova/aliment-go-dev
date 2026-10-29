// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AccountResponse _$AccountResponseFromJson(Map<String, dynamic> json) =>
    AccountResponse(
      email: json['email'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      counts: AccountCountsResponse.fromJson(
        json['counts'] as Map<String, dynamic>,
      ),
    );

AccountCountsResponse _$AccountCountsResponseFromJson(
  Map<String, dynamic> json,
) => AccountCountsResponse(
  casesActive: (json['cases_active'] as num).toInt(),
  casesTotal: (json['cases_total'] as num).toInt(),
  documents: (json['documents'] as num).toInt(),
  submissions: (json['submissions'] as num).toInt(),
);
