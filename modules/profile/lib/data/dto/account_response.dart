import 'package:json_annotation/json_annotation.dart';

part 'account_response.g.dart';

/// Ответ `GET /me` — схема `Account`.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class AccountResponse {
  const AccountResponse({
    required this.email,
    required this.createdAt,
    required this.counts,
  });

  factory AccountResponse.fromJson(Map<String, dynamic> json) =>
      _$AccountResponseFromJson(json);

  final String email;
  final DateTime createdAt;
  final AccountCountsResponse counts;
}

@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class AccountCountsResponse {
  const AccountCountsResponse({
    required this.casesActive,
    required this.casesTotal,
    required this.documents,
    required this.submissions,
  });

  factory AccountCountsResponse.fromJson(Map<String, dynamic> json) =>
      _$AccountCountsResponseFromJson(json);

  final int casesActive;
  final int casesTotal;
  final int documents;
  final int submissions;
}
