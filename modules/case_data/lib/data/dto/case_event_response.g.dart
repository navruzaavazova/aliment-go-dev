// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'case_event_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CaseEventResponse _$CaseEventResponseFromJson(Map<String, dynamic> json) =>
    CaseEventResponse(
      id: json['id'] as String,
      kind: json['kind'] as String,
      at: DateTime.parse(json['at'] as String),
      turn: json['turn'] == null
          ? null
          : TurnDigestResponse.fromJson(json['turn'] as Map<String, dynamic>),
      planVersion: json['plan_version'] == null
          ? null
          : PlanVersionEventResponse.fromJson(
              json['plan_version'] as Map<String, dynamic>,
            ),
      submission: json['submission'] == null
          ? null
          : SubmissionEventResponse.fromJson(
              json['submission'] as Map<String, dynamic>,
            ),
      response: json['response'] == null
          ? null
          : ResponseEventResponse.fromJson(
              json['response'] as Map<String, dynamic>,
            ),
      documentPrepared: json['document_prepared'] == null
          ? null
          : DocumentPreparedEventResponse.fromJson(
              json['document_prepared'] as Map<String, dynamic>,
            ),
    );

TurnDigestResponse _$TurnDigestResponseFromJson(Map<String, dynamic> json) =>
    TurnDigestResponse(
      turnId: json['turn_id'] as String,
      caseId: json['case_id'] as String,
      index: (json['index'] as num).toInt(),
      status: TurnStatus.fromWire(json['status']),
      first: json['first'] as bool,
      clarificationsCount: (json['clarifications_count'] as num).toInt(),
      resumable: json['resumable'] as bool,
      createdAt: DateTime.parse(json['created_at'] as String),
      failure: json['failure'] == null
          ? null
          : TurnFailureResponse.fromJson(
              json['failure'] as Map<String, dynamic>,
            ),
      gist: json['gist'] as String?,
      planVersion: (json['plan_version'] as num?)?.toInt(),
      clarifications:
          (json['clarifications'] as List<dynamic>?)
              ?.map(
                (e) =>
                    ClarificationResponse.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const [],
    );

ClarificationResponse _$ClarificationResponseFromJson(
  Map<String, dynamic> json,
) => ClarificationResponse(
  questionId: json['question_id'] as String,
  answer: json['answer'],
  assumed: json['assumed'] as bool? ?? false,
);

PlanVersionEventResponse _$PlanVersionEventResponseFromJson(
  Map<String, dynamic> json,
) => PlanVersionEventResponse(
  version: (json['version'] as num).toInt(),
  turnId: json['turn_id'] as String,
  stepsCount: (json['steps_count'] as num).toInt(),
  documentsCount: (json['documents_count'] as num).toInt(),
  isCurrent: json['is_current'] as bool,
);

SubmissionEventResponse _$SubmissionEventResponseFromJson(
  Map<String, dynamic> json,
) => SubmissionEventResponse(
  count: (json['count'] as num).toInt(),
  channel: $enumDecode(
    _$SubmissionChannelEnumMap,
    json['channel'],
    unknownValue: SubmissionChannel.unknown,
  ),
);

const _$SubmissionChannelEnumMap = {
  SubmissionChannel.inPerson: 'in_person',
  SubmissionChannel.post: 'post',
  SubmissionChannel.unknown: 'unknown',
};

ResponseEventResponse _$ResponseEventResponseFromJson(
  Map<String, dynamic> json,
) => ResponseEventResponse(
  submissionId: json['submission_id'] as String,
  templateId: json['template_id'] as String,
  response: $enumDecode(
    _$SubmissionResponseEnumMap,
    json['response'],
    unknownValue: SubmissionResponse.unknown,
  ),
  appealDueAt: json['appeal_due_at'] == null
      ? null
      : DateTime.parse(json['appeal_due_at'] as String),
);

const _$SubmissionResponseEnumMap = {
  SubmissionResponse.none: 'none',
  SubmissionResponse.refusal: 'refusal',
  SubmissionResponse.formalReply: 'formal_reply',
  SubmissionResponse.certificate: 'certificate',
  SubmissionResponse.notice: 'notice',
  SubmissionResponse.fulfilled: 'fulfilled',
  SubmissionResponse.unknown: 'unknown',
};

DocumentPreparedEventResponse _$DocumentPreparedEventResponseFromJson(
  Map<String, dynamic> json,
) => DocumentPreparedEventResponse(
  templateIds: (json['template_ids'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
);
