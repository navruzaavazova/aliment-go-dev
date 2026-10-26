import 'package:case_data/data/dto/nearest_reply_response.dart';
import 'package:json_annotation/json_annotation.dart';

part 'case_digest_response.g.dart';

/// `CaseSummary.digest` — схема `CaseDigest` контракта (D69).
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class CaseDigestResponse {
  const CaseDigestResponse({
    this.debtorShortName,
    this.submissions = 0,
    this.counts,
    this.nearestReply,
    this.factsUpdatedAt,
  });

  factory CaseDigestResponse.fromJson(Map<String, dynamic> json) =>
      _$CaseDigestResponseFromJson(json);

  final String? debtorShortName;

  @JsonKey(defaultValue: 0)
  final int submissions;

  /// Обязательное; у сервера без поля — нули.
  final CaseCountsResponse? counts;

  final NearestReplyResponse? nearestReply;
  final DateTime? factsUpdatedAt;
}

/// `CaseDigest.counts`. Поля обязательные; без поля — `0`, а не падение.
@JsonSerializable(createToJson: false, fieldRename: FieldRename.snake)
class CaseCountsResponse {
  const CaseCountsResponse({
    this.appeals = 0,
    this.missingData = 0,
    this.readyToSubmit = 0,
    this.awaitingReply = 0,
  });

  factory CaseCountsResponse.fromJson(Map<String, dynamic> json) =>
      _$CaseCountsResponseFromJson(json);

  @JsonKey(defaultValue: 0)
  final int appeals;

  @JsonKey(defaultValue: 0)
  final int missingData;

  @JsonKey(defaultValue: 0)
  final int readyToSubmit;

  @JsonKey(defaultValue: 0)
  final int awaitingReply;
}
