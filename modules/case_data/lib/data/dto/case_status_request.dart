import 'package:json_annotation/json_annotation.dart';

part 'case_status_request.g.dart';

/// Тело `PATCH /api/v1/cases/{id}` — завершить или вернуть в работу.
@JsonSerializable(createFactory: false, fieldRename: FieldRename.snake)
class CaseStatusRequest {
  const CaseStatusRequest({required this.status});

  static const String archived = 'archived';
  static const String active = 'active';

  final String status;

  Map<String, dynamic> toJson() => _$CaseStatusRequestToJson(this);
}
