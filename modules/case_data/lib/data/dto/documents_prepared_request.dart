import 'package:alimony_core/alimony_core.dart';
import 'package:json_annotation/json_annotation.dart';

part 'documents_prepared_request.g.dart';

/// Тело `POST /api/v1/cases/{case_id}/prepared-documents` — схема
/// `DocumentsPreparedRequest` контракта (AG-0046, `proposed`). ПДн нет.
@JsonSerializable(createFactory: false, fieldRename: FieldRename.snake)
class DocumentsPreparedRequest {
  const DocumentsPreparedRequest({
    required this.templateIds,
    required this.action,
    required this.localDate,
  });

  static const String download = 'download';
  static const String share = 'share';

  final List<String> templateIds;

  /// [download] или [share].
  final String action;

  /// День на устройстве — день склейки повторов на бэкенде.
  @DateOnlyJson()
  final DateTime localDate;

  Map<String, dynamic> toJson() => _$DocumentsPreparedRequestToJson(this);
}
