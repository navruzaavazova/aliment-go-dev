import 'package:json_annotation/json_annotation.dart';

part 'case_rename_request.g.dart';

/// Тело `PATCH /api/v1/cases/{id}` — переименование (AG-0031).
///
/// Merge-patch: `custom_title: null` уходит явно — это «вернуть название
/// из плана», а не «поле не трогать».
@JsonSerializable(createFactory: false, fieldRename: FieldRename.snake)
class CaseRenameRequest {
  const CaseRenameRequest({required this.customTitle});

  @JsonKey(includeIfNull: true)
  final String? customTitle;

  Map<String, dynamic> toJson() => _$CaseRenameRequestToJson(this);
}
