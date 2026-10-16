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
    // Группа 2 (D66): поля, раскрытие, «Ничего из этого».
    Question(
      id: 'q5_7',
      block: 'debtor',
      text: 'Работодатель — название, адрес',
      type: QuestionType.fields,
      options: [],
      fields: [
        QuestionField(key: 'name', label: 'Название', required: true),
        QuestionField(key: 'address', label: 'Адрес', required: false),
      ],
      field: 'debtor.employer',
    ),
    Question(
      id: 'q5_9',
      block: 'debtor',
      text: 'Уходил ли должник на больничный?',
      type: QuestionType.single,
      options: [
        QuestionOption(value: 'yes', label: 'Да'),
        QuestionOption(value: 'no', label: 'Нет'),
        QuestionOption(value: 'unknown', label: 'Не знаю'),
      ],
      followUp: QuestionFollowUp(
        onValue: 'yes',
        kind: QuestionFollowUpKind.yearPeriod,
      ),
      field: 'debtor_profile.sick_leave',
    ),
    Question(
      id: 'q5_13',
      block: 'debtor',
      text: 'Что из этого относится к должнику?',
      type: QuestionType.multi,
      options: [
        QuestionOption(
          value: 'driving_main_income',
          label: 'Основной доход — права',
        ),
        QuestionOption(
          value: 'disabled_debtor',
          label: 'Инвалид I или II группы',
        ),
        QuestionOption(
          value: 'none',
          label: 'Ничего из этого',
          exclusive: true,
        ),
      ],
      field: 'debtor_profile.license_exceptions',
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

/// Раунд группы 2 (D66): поля, раскрытие и «Ничего из этого».
final List<Question> fixtureGroup2Round = <Question>[
  fixtureBank['q5_7']!,
  fixtureBank['q5_9']!,
  fixtureBank['q5_13']!,
];
