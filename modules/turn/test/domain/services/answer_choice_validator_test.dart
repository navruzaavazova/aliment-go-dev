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

  AnswerChoice yes(String from, String to, {bool toToday = false}) =>
      AnswerChoice.values(
        _yes,
        period: AnswerPeriodDraft(from: from, to: to, toToday: toToday),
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
    test('«Да» без периода — ответ полный: период необязателен (D67)', () {
      expect(validate(sickLeave, const AnswerChoice.values({'yes'})), isNull);
      expect(validate(sickLeave, yes('', '')), isNull);
    });

    test('годы — период, один год, «с» без «по», «по сегодня» — ок', () {
      expect(validate(sickLeave, yes('2022', '2024')), isNull);
      expect(validate(sickLeave, yes('2026', '2026')), isNull);
      expect(validate(sickLeave, yes('2022', '')), isNull);
      expect(validate(sickLeave, yes('2022', '', toToday: true)), isNull);
    });

    test('не годами — periodInvalid', () {
      for (final (from, to) in [
        ('22', '2024'),
        ('2024', '2022'),
        ('2022', '2027'),
        ('1899', '2020'),
        ('2027', ''),
        ('', '2024'),
        ('2022', '24'),
      ]) {
        expect(
          validate(sickLeave, yes(from, to)),
          QuestionAnswerError.periodInvalid,
          reason: '$from–$to',
        );
      }
      expect(
        validate(sickLeave, yes('', '', toToday: true)),
        QuestionAnswerError.periodInvalid,
        reason: 'по сегодня без «с»',
      );
    });

    test('«Нет» и «Не знаю» — без периода', () {
      expect(validate(sickLeave, const AnswerChoice.values({'no'})), isNull);
      expect(
        validate(sickLeave, const AnswerChoice.values({'unknown'})),
        isNull,
      );
    });

    test('parsePeriod — YearPeriod; один год и «по сегодня» (D67)', () {
      YearPeriod? parse(AnswerPeriodDraft draft) =>
          AnswerChoiceValidator.parsePeriod(draft, currentYear: year);

      expect(
        parse(const AnswerPeriodDraft(from: '2022', to: '2024')),
        const YearPeriod(fromYear: 2022, toYear: 2024),
      );
      expect(
        parse(const AnswerPeriodDraft(from: '2022')),
        const YearPeriod(fromYear: 2022, toYear: 2022),
      );
      expect(
        parse(const AnswerPeriodDraft(from: '2022', toToday: true)),
        const YearPeriod(fromYear: 2022),
      );
      expect(parse(const AnswerPeriodDraft()), isNull);
    });
  });

  group('«Ничего из этого»', () {
    test('ничего не отмечено — nothingSelected', () {
      expect(validate(exceptions, null), QuestionAnswerError.nothingSelected);
    });

    test('отмечено — ответ', () {
      expect(validate(exceptions, const AnswerChoice.values({'none'})), isNull);
      expect(
        validate(
          exceptions,
          const AnswerChoice.values({'driving_main_income'}),
        ),
        isNull,
      );
      expect(validate(exceptions, const AnswerChoice.unknown()), isNull);
    });
  });
}
