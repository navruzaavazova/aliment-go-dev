import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/data/dto/turn_response.dart';
import 'package:case_data/data/mapper/turn_input_mapper.dart';
import 'package:case_data/data/mapper/turn_mapper.dart';
import 'package:case_data/domain/entities/question_answer.dart';
import 'package:case_data/domain/entities/turn_input.dart';
import 'package:case_data/domain/entities/turn_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Ввод → тело запроса → `Turn.input` с сервера → ввод: S10 и «Повторить»
  /// видят ход таким же, каким его запустили.
  TurnInput roundTrip(TurnInput input) => TurnResponse(
    id: 'turn-1',
    caseId: 'case-1',
    status: TurnStatus.processing,
    input: input.toRequest().toJson(),
    createdAt: DateTime.utc(2026, 11, 4),
  ).toEntity().input;

  test('ход блока — block_id и answers, других ключей нет', () {
    expect(
      const BlockTurnInput(blockId: 'search', answers: []).toRequest().toJson(),
      {'block_id': 'search', 'answers': <Object>[]},
    );
  });

  test('ход с ответами — без block_id', () {
    expect(
      const AnswersTurnInput([
        QuestionAnswer(questionId: 'q5_1', value: StringAnswerValue('no')),
      ]).toRequest().toJson().keys,
      ['answers'],
    );
  });

  test('ход блока со всеми формами D74 — туда и обратно без потерь', () {
    final input = BlockTurnInput(
      blockId: 'penalty',
      answers: [
        QuestionAnswer(
          questionId: 'q15_2',
          value: DateFollowUpAnswerValue(
            status: 'yes',
            date: DateTime(2026, 3, 14),
          ),
        ),
        const QuestionAnswer(
          questionId: 'q14_2',
          value: MonthFollowUpAnswerValue(
            status: 'yes',
            period: MonthPeriod(
              fromMonth: YearMonth(2025, 1),
              toMonth: YearMonth(2025, 6),
            ),
          ),
        ),
        const QuestionAnswer(
          questionId: 'q13_2',
          value: MultiFollowUpAnswerValue(values: ['other'], text: 'Текст'),
        ),
        const QuestionAnswer(
          questionId: 'q13_9',
          value: TextFollowUpAnswerValue(status: 'yes', text: 'Текст'),
        ),
        const QuestionAnswer(
          questionId: 'q4_1',
          value: StringAnswerValue('no'),
        ),
      ],
    );

    expect(roundTrip(input), input);
  });

  test('дата раскрытия — одна дата без времени', () {
    final json = BlockTurnInput(
      blockId: 'koap_5_35_1',
      answers: [
        QuestionAnswer(
          questionId: 'q15_2',
          value: DateFollowUpAnswerValue(
            status: 'yes',
            date: DateTime(2026, 3, 4),
          ),
        ),
      ],
    ).toRequest().toJson();

    expect(json['answers'], [
      {
        'question_id': 'q15_2',
        'value': {'status': 'yes', 'date': '2026-03-04'},
      },
    ]);
  });
}
