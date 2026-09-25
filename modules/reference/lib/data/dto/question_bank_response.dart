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

  Map<String, dynamic> toJson() => _$QuestionDtoToJson(this);
}

/// Схема `QuestionOption`.
@JsonSerializable()
class QuestionOptionDto {
  const QuestionOptionDto({required this.value, required this.label});

  factory QuestionOptionDto.fromJson(Map<String, dynamic> json) =>
      _$QuestionOptionDtoFromJson(json);

  final String value;
  final String label;

  Map<String, dynamic> toJson() => _$QuestionOptionDtoToJson(this);
}
