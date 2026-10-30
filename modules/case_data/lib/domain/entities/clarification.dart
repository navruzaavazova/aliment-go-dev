import 'package:case_data/domain/entities/question_answer.dart';
import 'package:equatable/equatable.dart';

/// Уточнение разбора — вопрос S7 и ответ (`Clarification` контракта, D72).
/// Текст вопроса и подписи вариантов — из банка вопросов.
class Clarification extends Equatable {
  const Clarification({
    required this.questionId,
    required this.isAssumed,
    this.answer,
  });

  final String questionId;

  /// Ответ как отправлен. У ответа `fields` — [NullAnswerValue]: значение
  /// с ПДн сервер не отдаёт (D66). `null` — форма, которой клиент не знает
  /// (число, дата, период).
  final AnswerValue? answer;

  /// Ответ «Не знаю»: поле фактов осталось неизвестным, план строит
  /// допущение. Ставит бэкенд — у `fields` по [answer] этого не отличить.
  final bool isAssumed;

  @override
  List<Object?> get props => [questionId, answer, isAssumed];
}
