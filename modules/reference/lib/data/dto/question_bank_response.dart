import 'package:json_annotation/json_annotation.dart';
import 'package:reference/domain/entities/question.dart';

part 'question_bank_response.g.dart';

/// Ответ `GET /question-bank` — схема `QuestionBank`. Он же — формат кэша
/// на устройстве, поэтому с `toJson`.
@JsonSerializable(explicitToJson: true)
class QuestionBankResponse {
  const QuestionBankResponse({
    required this.version,
    required this.questions,
    this.blocks,
  });

  factory QuestionBankResponse.fromJson(Map<String, dynamic> json) =>
      _$QuestionBankResponseFromJson(json);

  final String version;
  final List<QuestionDto> questions;

  /// Справочник спецблоков (D74). `null` — ключа нет: так лежит кэш,
  /// записанный клиентом до AG-0037, без `blocks` и `show_if` — он протух
  /// ([hasBlocks]). Ответ сервера без ключа пишется в кэш пустым списком
  /// ([withBlocks]).
  final List<QuestionBlockDto>? blocks;

  /// Записан клиентом, который знает `blocks`.
  bool get hasBlocks => blocks != null;

  /// Тот же ответ с `blocks: []` вместо отсутствующего ключа.
  QuestionBankResponse withBlocks() => hasBlocks
      ? this
      : QuestionBankResponse(
          version: version,
          questions: questions,
          blocks: const [],
        );

  Map<String, dynamic> toJson() => _$QuestionBankResponseToJson(this);
}

/// Схема `Question`. `ask_when` — подсказка модели; клиент разбирает
/// только значение `on_reply` (AG-0043, D75).
@JsonSerializable(explicitToJson: true)
class QuestionDto {
  const QuestionDto({
    required this.id,
    required this.block,
    required this.text,
    required this.type,
    required this.options,
    required this.field,
    this.fields = const [],
    this.followUp,
    this.showIf,
    this.askWhen,
  });

  factory QuestionDto.fromJson(Map<String, dynamic> json) =>
      _$QuestionDtoFromJson(json);

  final String id;
  final String block;
  final String text;

  @JsonKey(unknownEnumValue: QuestionType.unknown)
  final QuestionType type;

  final List<QuestionOptionDto> options;
  final String field;

  /// Нет ключа — пусто: старый кэш и банк до D66.
  @JsonKey(defaultValue: <QuestionFieldDto>[])
  final List<QuestionFieldDto> fields;

  @JsonKey(name: 'follow_up')
  final QuestionFollowUpDto? followUp;

  @JsonKey(name: 'show_if')
  final QuestionShowIfDto? showIf;

  /// Нет ключа — `null`: старый кэш.
  @JsonKey(name: 'ask_when')
  final String? askWhen;

  Map<String, dynamic> toJson() => _$QuestionDtoToJson(this);
}

/// Схема `QuestionOption`.
@JsonSerializable()
class QuestionOptionDto {
  const QuestionOptionDto({
    required this.value,
    required this.label,
    this.exclusive = false,
  });

  factory QuestionOptionDto.fromJson(Map<String, dynamic> json) =>
      _$QuestionOptionDtoFromJson(json);

  final String value;
  final String label;

  @JsonKey(defaultValue: false)
  final bool exclusive;

  Map<String, dynamic> toJson() => _$QuestionOptionDtoToJson(this);
}

/// Схема `QuestionField`.
@JsonSerializable()
class QuestionFieldDto {
  const QuestionFieldDto({
    required this.key,
    required this.label,
    required this.required,
  });

  factory QuestionFieldDto.fromJson(Map<String, dynamic> json) =>
      _$QuestionFieldDtoFromJson(json);

  final String key;
  final String label;
  final bool required;

  Map<String, dynamic> toJson() => _$QuestionFieldDtoToJson(this);
}

/// Схема `QuestionFollowUp`.
@JsonSerializable(fieldRename: FieldRename.snake)
class QuestionFollowUpDto {
  const QuestionFollowUpDto({
    required this.onValue,
    required this.type,
    this.label,
    this.maxLength,
  });

  factory QuestionFollowUpDto.fromJson(Map<String, dynamic> json) =>
      _$QuestionFollowUpDtoFromJson(json);

  final String onValue;

  @JsonKey(unknownEnumValue: QuestionFollowUpKind.unknown)
  final QuestionFollowUpKind type;

  final String? label;
  final int? maxLength;

  Map<String, dynamic> toJson() => _$QuestionFollowUpDtoToJson(this);
}

/// Схема `QuestionShowIf`.
@JsonSerializable(fieldRename: FieldRename.snake)
class QuestionShowIfDto {
  const QuestionShowIfDto({required this.questionId, required this.values});

  factory QuestionShowIfDto.fromJson(Map<String, dynamic> json) =>
      _$QuestionShowIfDtoFromJson(json);

  final String questionId;
  final List<String> values;

  Map<String, dynamic> toJson() => _$QuestionShowIfDtoToJson(this);
}

/// Схема `QuestionBlock`.
@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class QuestionBlockDto {
  const QuestionBlockDto({
    required this.id,
    required this.title,
    required this.hint,
    required this.order,
    this.closedReasons = const [],
    this.checklists = const [],
  });

  factory QuestionBlockDto.fromJson(Map<String, dynamic> json) =>
      _$QuestionBlockDtoFromJson(json);

  final String id;
  final String title;
  final String hint;
  final int order;

  @JsonKey(defaultValue: <BlockClosedReasonDto>[])
  final List<BlockClosedReasonDto> closedReasons;

  @JsonKey(defaultValue: <BlockChecklistDto>[])
  final List<BlockChecklistDto> checklists;

  Map<String, dynamic> toJson() => _$QuestionBlockDtoToJson(this);
}

/// Элемент `QuestionBlock.closed_reasons`.
@JsonSerializable()
class BlockClosedReasonDto {
  const BlockClosedReasonDto({required this.code, required this.text});

  factory BlockClosedReasonDto.fromJson(Map<String, dynamic> json) =>
      _$BlockClosedReasonDtoFromJson(json);

  final String code;
  final String text;

  Map<String, dynamic> toJson() => _$BlockClosedReasonDtoToJson(this);
}

/// Элемент `QuestionBlock.checklists`.
@JsonSerializable()
class BlockChecklistDto {
  const BlockChecklistDto({required this.id, required this.items});

  factory BlockChecklistDto.fromJson(Map<String, dynamic> json) =>
      _$BlockChecklistDtoFromJson(json);

  final String id;
  final List<String> items;

  Map<String, dynamic> toJson() => _$BlockChecklistDtoToJson(this);
}
