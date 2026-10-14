import 'package:alimony_core/alimony_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reference/reference.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/services/answer_choice_validator.dart';

import '../../support/questions_fixture.dart';

/// «Да» раскрытия (D66).
const _yes = {'yes'};

void main() {
  const year = 2026;
  final employer = fixtureBank['q5_7']!;
  final sickLeave = fixtureBank['q5_9']!;
  final exceptions = fixtureBank['q5_13']!;
  final employment = fixtureBank['q5_1']!;
  final debt = fixtureBank['q9_1']!;

  QuestionAnswerError? validate(Question question, AnswerChoice? choice) =>
      AnswerChoiceValidator.validate(question, choice, currentYear: year);

  AnswerChoice yes(String from, String to) => AnswerChoice.values(
    _yes,
    period: AnswerPeriodDraft(from: from, to: to),
  );

  group('общее', () {
    test('ответа нет — notAnswered; «Не знаю» — ответ', () {
      expect(validate(employment, null), QuestionAnswerError.notAnswered);
      expect(validate(employment, const AnswerChoice.unknown()), isNull);
      expect(
        validate(employment, const AnswerChoice.values({'employed'})),
        isNull,
      );
    });

    test('вопрос без ввода — только «Не знаю»', () {
      expect(validate(debt, null), QuestionAnswerError.notAnswered);
      expect(validate(debt, const AnswerChoice.unknown()), isNull);
    });
  });

  group('поля', () {
    test('пустое обязательное — requiredFieldEmpty и его ключ', () {
      const onlyAddress = AnswerChoice.fields({'address': 'Москва'});

      expect(validate(employer, null), QuestionAnswerError.requiredFieldEmpty);
      expect(
        validate(employer, onlyAddress),
        QuestionAnswerError.requiredFieldEmpty,
      );
      expect(AnswerChoiceValidator.emptyRequiredFields(employer, onlyAddress), {
        'name',
      });
    });

    test('пробелы — пусто', () {
      expect(
        validate(employer, const AnswerChoice.fields({'name': '  '})),
        QuestionAnswerError.requiredFieldEmpty,
      );
    });

    test('только название — ответ; «Не знаю» — ответ', () {
      expect(
        validate(employer, const AnswerChoice.fields({'name': 'ООО'})),
        isNull,
      );
      expect(validate(employer, const AnswerChoice.unknown()), isNull);
    });
  });

  group('раскрытие', () {
    test('«Да» без периода или с половиной — periodMissing', () {
      expect(
        validate(sickLeave, const AnswerChoice.values({'yes'})),
        QuestionAnswerError.periodMissing,
      );
      expect(
        validate(sickLeave, yes('2022', '')),
        QuestionAnswerError.periodMissing,
      );
    });

    test('годы — периоды ок, один год ок', () {
      expect(validate(sickLeave, yes('2022', '2024')), isNull);
      expect(validate(sickLeave, yes('2026', '2026')), isNull);
    });

    test('не годами — periodInvalid', () {
      for (final (from, to) in [
        ('22', '2024'),
        ('2024', '2022'),
        ('2022', '2027'),
        ('1899', '2020'),
      ]) {
        expect(
          validate(sickLeave, yes(from, to)),
          QuestionAnswerError.periodInvalid,
          reason: '$from–$to',
        );
      }
    });

    test('«Нет» и «Не знаю» — без периода', () {
      expect(validate(sickLeave, const AnswerChoice.values({'no'})), isNull);
      expect(
        validate(sickLeave, const AnswerChoice.values({'unknown'})),
        isNull,
      );
    });

    test('parsePeriod — YearPeriod', () {
      expect(
        AnswerChoiceValidator.parsePeriod(
          const AnswerPeriodDraft(from: '2022', to: '2024'),
          currentYear: year,
        ),
        const YearPeriod(fromYear: 2022, toYear: 2024),
      );
    });
  });

  group('«Ничего из этого»', () {
    test('ничего не отмечено — nothingSelected', () {
      expect(validate(exceptions, null), QuestionAnswerError.nothingSelected);
    });

    test('отмечено — ответ', () {
      expect(validate(exceptions, const AnswerChoice.values({'none'})), isNull);
      expect(
        validate(exceptions, const AnswerChoice.values({'not_driving'})),
        isNull,
      );
      expect(validate(exceptions, const AnswerChoice.unknown()), isNull);
    });
  });
}
