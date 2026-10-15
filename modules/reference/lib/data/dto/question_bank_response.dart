import 'package:json_annotation/json_annotation.dart';
import 'package:reference/domain/entities/question.dart';

part 'question_bank_response.g.dart';

/// Ответ `GET /question-bank` — схема `QuestionBank`. Он же — формат кэша
/// на устройстве, поэтому с `toJson`.
@JsonSerializable(explicitToJson: true)
class QuestionBankResponse {
  const QuestionBankResponse({required this.version, required this.questions});

  factory QuestionBankResponse.fromJson(Map<String, dynamic> json) =>
      _$QuestionBankResponseFromJson(json);

  final String version;
  final List<QuestionDto> questions;

  Map<String, dynamic> toJson() => _$QuestionBankResponseToJson(this);
}

/// Схема `Question`. `ask_when` не маппится — подсказка модели.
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
@JsonSerializable()
class QuestionFollowUpDto {
  const QuestionFollowUpDto({required this.onValue, required this.type});

  factory QuestionFollowUpDto.fromJson(Map<String, dynamic> json) =>
      _$QuestionFollowUpDtoFromJson(json);

  @JsonKey(name: 'on_value')
  final String onValue;

  @JsonKey(unknownEnumValue: QuestionFollowUpKind.unknown)
  final QuestionFollowUpKind type;

  Map<String, dynamic> toJson() => _$QuestionFollowUpDtoToJson(this);
}
