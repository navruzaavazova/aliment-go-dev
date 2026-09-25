import 'package:reference/reference.dart';

/// Банк вопросов в доменном виде: формулировки — наши заглушки, не банк
/// клиента. Разбор ответа `/question-bank` тестирует модуль `reference`.
final QuestionBank fixtureBank = QuestionBank(
  version: 'v1',
  questions: const [
    Question(
      id: 'q5_1',
      block: 'debtor',
      text: 'Работает ли должник официально?',
      type: QuestionType.single,
      options: [
        QuestionOption(value: 'employed', label: 'Да, официально'),
        QuestionOption(value: 'unemployed', label: 'Нет'),
        QuestionOption(value: 'unknown', label: 'Не знаю'),
      ],
      field: 'debtor_profile.employment',
    ),
    Question(
      id: 'q7_2',
      block: 'bailiff',
      text: 'Что уже сделал пристав?',
      type: QuestionType.multi,
      options: [
        QuestionOption(value: 'no_search', label: 'Не объявлял розыск'),
        QuestionOption(value: 'no_arrest', label: 'Не арестовывал счета'),
      ],
      field: 'bailiff_work.problems',
    ),
    Question(
      id: 'q9_1',
      block: 'debt',
      text: 'Какой сейчас долг?',
      type: QuestionType.number,
      options: [],
      field: 'debt.amount',
    ),
  ],
);

/// Раунд из трёх вопросов: `single` с `unknown` в банке, `multi` без него
/// и `number`, для которого поля нет.
final List<Question> fixtureRound = <Question>[
  fixtureBank['q5_1']!,
  fixtureBank['q7_2']!,
  fixtureBank['q9_1']!,
];
