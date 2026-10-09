import 'package:alimony_core/json/date_only_json.dart';
import 'package:alimony_core/models/enums/refusal_kind.dart';
import 'package:alimony_core/models/enums/submission_channel.dart';
import 'package:alimony_core/models/enums/submission_response.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'submission.g.dart';

/// Что уже подавали приставу (`Facts.submissions[]`), шаг S4.5.
///
/// Смысл шага — не предлагать в плане то, что уже подано, и по отпискам сразу
/// идти в жалобу. Сроки в рабочих днях по каждой подаче считает код, в фактах
/// их нет (D13).
@JsonSerializable(fieldRename: FieldRename.snake)
class Submission extends Equatable {
  const Submission({
    required this.templateId,
    required this.submittedAt,
    required this.channel,
    this.id,
    this.deliveredAt,
    this.response = SubmissionResponse.none,
    this.responseAt,
    this.refusalKind,
  });

  factory Submission.fromJson(Map<String, dynamic> json) =>
      _$SubmissionFromJson(json);

  /// Id подачи — ставит сервер: у новой подачи до записи `null`, в JSON
  /// ключа нет (D63). Нужен для правки и удаления подачи; в модель не уходит.
  @JsonKey(includeIfNull: false)
  final String? id;

  /// Id документа каталога — `req_`, `pet_`, `complaint_`, `claim_`, `notice_` (D18).
  final String templateId;

  @DateOnlyJson()
  final DateTime submittedAt;

  @JsonKey(unknownEnumValue: SubmissionChannel.unknown)
  final SubmissionChannel channel;

  /// Штамп ОСП или вручение почтой — от этой даты отсчитываются сроки.
  @DateOnlyNullableJson()
  final DateTime? deliveredAt;

  @JsonKey(unknownEnumValue: SubmissionResponse.unknown)
  final SubmissionResponse response;

  @DateOnlyNullableJson()
  final DateTime? responseAt;

  /// Вид отказа — только при [response] `refusal` у документов по 5.35.1 КоАП
  /// и 157 УК, иначе `null` (D59).
  @JsonKey(unknownEnumValue: RefusalKind.unknown)
  final RefusalKind? refusalKind;

  Map<String, dynamic> toJson() => _$SubmissionToJson(this);

  @override
  List<Object?> get props => [
    id,
    templateId,
    submittedAt,
    channel,
    deliveredAt,
    response,
    responseAt,
    refusalKind,
  ];
}
