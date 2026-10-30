// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'case_event_page_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CaseEventPageResponse _$CaseEventPageResponseFromJson(
  Map<String, dynamic> json,
) => CaseEventPageResponse(
  items: (json['items'] as List<dynamic>)
      .map((e) => e as Map<String, dynamic>)
      .toList(),
  nextCursor: json['next_cursor'] as String?,
);
