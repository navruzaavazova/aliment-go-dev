import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:turn/domain/entities/answer_choice.dart';

part 'answers_draft.g.dart';

/// Черновик S7: выбор по вопросам раунда хода [turnId] и что уже уходило
/// на сервер. Образец — черновик S5.
///
/// Значения — `value` вариантов банка и период (`x-pii: false`); поля
/// `fields` (ПДн, D66) в JSON не попадают — их хранит `SecureStorage`.
@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class AnswersDraft extends Equatable {
  const AnswersDraft({
    required this.turnId,
    this.choices = const {},
    this.idempotencyKey,
    this.sentChoices,
  });

  factory AnswersDraft.fromJson(Map<String, dynamic> json) =>
      _$AnswersDraftFromJson(json);

  /// Ход с `need_info`, на вопросы которого отвечают.
  final String turnId;

  /// Выбор по `question_id`.
  final Map<String, AnswerChoice> choices;

  /// `Idempotency-Key` последней отправки. Повтор тех же [sentChoices]
  /// уходит с ним же: если ответ `202` потерялся, сервер отдаст тот же ход.
  final String? idempotencyKey;

  /// Выбор, который уходил с [idempotencyKey]. Другой выбор — другой ход
  /// и новый ключ.
  final Map<String, AnswerChoice>? sentChoices;

  /// Тот же черновик с новым выбором — отправка не забывается.
  AnswersDraft withChoices(Map<String, AnswerChoice> choices) => AnswersDraft(
    turnId: turnId,
    choices: choices,
    idempotencyKey: idempotencyKey,
    sentChoices: sentChoices,
  );

  /// Тот же выбор без памяти об отправке: следующий запрос — с новым ключом.
  AnswersDraft withoutSending() =>
      AnswersDraft(turnId: turnId, choices: choices);

  Map<String, dynamic> toJson() => _$AnswersDraftToJson(this);

  @override
  List<Object?> get props => [turnId, choices, idempotencyKey, sentChoices];
}
