import 'package:json_annotation/json_annotation.dart';

part 'answer_dto.g.dart';

/// Элемент `answers` в теле запуска хода — схема `Answer`.
///
/// [value] уходит и как `null`: это «Не знаю» у вопроса без варианта
/// `unknown`, полноценный ответ (D44).
@JsonSerializable(createFactory: false, fieldRename: FieldRename.snake)
class AnswerDto {
  const AnswerDto({required this.questionId, required this.value});

  final String questionId;

  /// Строка (`single`), список строк (`multi`), объект `fields` или
  /// `FollowUpAnswer` (D66), `null`.
  final Object? value;

  Map<String, dynamic> toJson() => _$AnswerDtoToJson(this);
}
