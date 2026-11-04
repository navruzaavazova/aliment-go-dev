import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:history/domain/clarification_resolver.dart';
import 'package:history/domain/entities/clarification_line.dart';

import '../support/history_fixture.dart';

void main() {
  ClarificationAnswer? answerOf(
    String questionId,
    AnswerValue? answer, {
    bool isAssumed = false,
  }) => ClarificationResolver.resolve(
    Clarification(questionId: questionId, answer: answer, isAssumed: isAssumed),
    HistoryFixture.bank,
  )?.answer;

  test('текст вопроса — из банка', () {
    final line = ClarificationResolver.resolve(
      const Clarification(
        questionId: 'q5_6',
        answer: StringAnswerValue('yes'),
        isAssumed: false,
      ),
      HistoryFixture.bank,
    );

    expect(line?.question, 'Ездит ли должник на автомобиле?');
  });

  test('вопроса нет в банке — строки нет, текст не сочиняем', () {
    expect(
      ClarificationResolver.resolve(
        const Clarification(
          questionId: 'q99_1',
          answer: StringAnswerValue('yes'),
          isAssumed: false,
        ),
        HistoryFixture.bank,
      ),
      isNull,
    );
  });

  group('ответ по форме', () {
    test('single — подпись варианта', () {
      expect(
        answerOf('q5_6', const StringAnswerValue('yes')),
        const ClarificationLabels(['Да']),
      );
    });

    test('значения нет среди вариантов — как есть', () {
      expect(
        answerOf('q5_1', const StringAnswerValue('moon')),
        const ClarificationLabels(['moon']),
      );
    });

    test('multi — подписи по порядку', () {
      expect(
        answerOf(
          'q7_2',
          const StringListAnswerValue(['inaction', 'no_response']),
        ),
        const ClarificationLabels([
          'Пристав бездействует',
          'Пристав не отвечает на обращения',
        ]),
      );
    });

    test('пустой multi — исключающий вариант «Ничего из этого»', () {
      expect(
        answerOf('q7_2', const StringListAnswerValue([])),
        const ClarificationLabels(['Ничего из этого']),
      );
    });

    test('«Не знаю»: допущение, unknown, null без варианта', () {
      expect(
        answerOf('q5_6', const StringAnswerValue('yes'), isAssumed: true),
        const ClarificationUnknown(),
      );
      expect(
        answerOf('q5_6', const StringAnswerValue('unknown')),
        const ClarificationUnknown(),
      );
      expect(
        answerOf('q5_1', const NullAnswerValue()),
        const ClarificationUnknown(),
      );
    });

    test('fields — значение с ПДн не отдаётся (D66)', () {
      expect(
        answerOf('q5_7', const NullAnswerValue()),
        const ClarificationWithheld(),
      );
      expect(
        answerOf('q5_7', const FieldsAnswerValue({'name': 'ООО'})),
        const ClarificationWithheld(),
      );
    });

    test('«Да» с периодом и «Не знаю» у раскрытия', () {
      expect(
        answerOf(
          'q5_6',
          const FollowUpAnswerValue(
            status: 'yes',
            period: YearPeriod(fromYear: 2022),
          ),
        ),
        const ClarificationFollowUp(
          label: 'Да',
          period: YearPeriod(fromYear: 2022),
        ),
      );
      expect(
        answerOf('q5_6', const FollowUpAnswerValue(status: 'unknown')),
        const ClarificationUnknown(),
      );
    });

    test('раскрытия спецблоков (D74) — подпись варианта без значения', () {
      expect(
        answerOf(
          'q5_6',
          DateFollowUpAnswerValue(status: 'yes', date: DateTime(2026, 3, 14)),
        ),
        const ClarificationLabels(['Да']),
      );
      expect(
        answerOf('q5_6', const MonthFollowUpAnswerValue(status: 'unknown')),
        const ClarificationUnknown(),
      );
      expect(
        answerOf('q5_6', const TextFollowUpAnswerValue(status: 'yes')),
        const ClarificationLabels(['Да']),
      );
    });

    test('multi с текстом (D74) — подписи вариантов, текст не показываем', () {
      expect(
        answerOf(
          'q7_2',
          const MultiFollowUpAnswerValue(values: ['inaction'], text: 'ПДн'),
        ),
        const ClarificationLabels(['Пристав бездействует']),
      );
    });

    test('незнакомая форма — недоступно', () {
      expect(answerOf('q5_6', null), const ClarificationUnavailable());
    });
  });
}
