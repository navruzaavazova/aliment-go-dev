import 'package:reference/reference.dart';

/// Спецблоки в доменном виде (D74): «Розыск» с `show_if` по полю анкеты,
/// «Неустойка» с раскрытием «месяц и год», «5.35.1» с датой, «Расчёт»
/// с текстом под «Другое». Формулировки — заглушки, не банк клиента.
final QuestionBank fixtureBlockBank = QuestionBank(
  version: 'v2',
  questions: const [
    Question(
      id: 'q4_1',
      block: 'search',
      text: 'Должник в розыске?',
      type: QuestionType.single,
      options: [
        QuestionOption(value: 'yes', label: 'Да'),
        QuestionOption(value: 'no', label: 'Нет'),
      ],
      field: 'debtor_profile.wanted',
    ),
    Question(
      id: 'q4_2',
      block: 'search',
      text: 'Скрывается?',
      type: QuestionType.single,
      options: [
        QuestionOption(value: 'self_hiding', label: 'Да, сам'),
        QuestionOption(value: 'no', label: 'Нет'),
      ],
      field: 'debtor_profile.hiding_signs',
    ),
    Question(
      id: 'q14_2',
      block: 'penalty',
      text: 'Взыскивали неустойку?',
      type: QuestionType.single,
      options: [
        QuestionOption(value: 'yes', label: 'Да'),
        QuestionOption(value: 'no', label: 'Нет'),
      ],
      followUp: QuestionFollowUp(
        onValue: 'yes',
        kind: QuestionFollowUpKind.monthPeriod,
        label: 'Период',
      ),
      field: 'liability.penalty_claimed',
    ),
    Question(
      id: 'q15_2',
      block: 'koap_5_35_1',
      text: 'Привлекался за год?',
      type: QuestionType.single,
      options: [
        QuestionOption(value: 'yes', label: 'Да (укажите дату)'),
        QuestionOption(value: 'no', label: 'Нет'),
        QuestionOption(value: 'unknown', label: 'Не знаю'),
      ],
      followUp: QuestionFollowUp(
        onValue: 'yes',
        kind: QuestionFollowUpKind.date,
        label: 'Дата постановления',
      ),
      field: 'blocks.koap_5_35_1.liable_last_year',
    ),
    Question(
      id: 'q13_2',
      block: 'debt_calc',
      text: 'В чём ошибка?',
      type: QuestionType.multi,
      options: [
        QuestionOption(value: 'arithmetic', label: 'Арифметика'),
        QuestionOption(value: 'other', label: 'Другое'),
      ],
      followUp: QuestionFollowUp(
        onValue: 'other',
        kind: QuestionFollowUpKind.text,
      ),
      field: 'blocks.debt_calc.errors',
    ),
  ],
  blocks: [
    QuestionBlock(id: 'search', title: 'Розыск', hint: 'Объявить', order: 1),
    QuestionBlock(
      id: 'penalty',
      title: 'Неустойка',
      hint: 'Взыскать',
      order: 2,
    ),
    QuestionBlock(
      id: 'koap_5_35_1',
      title: '5.35.1 КоАП',
      hint: 'Привлечь',
      order: 3,
    ),
    QuestionBlock(id: 'debt_calc', title: 'Расчёт', hint: 'Оспорить', order: 4),
  ],
);

/// q4_2 — при «Нет» на q4_1, как у клиента.
final Question fixtureHidingSigns = Question(
  id: 'q4_2',
  block: 'search',
  text: 'Скрывается?',
  type: QuestionType.single,
  options: const [
    QuestionOption(value: 'self_hiding', label: 'Да, сам'),
    QuestionOption(value: 'no', label: 'Нет'),
  ],
  field: 'debtor_profile.hiding_signs',
  showIf: QuestionShowIf(questionId: 'q4_1', values: const ['no']),
);

/// Банк, где у q4_2 есть `show_if` — `Question` с `showIf` не `const`.
final QuestionBank fixtureSearchBank = QuestionBank(
  version: 'v2',
  questions: [fixtureBlockBank['q4_1']!, fixtureHidingSigns],
  blocks: fixtureBlockBank.blocks,
);
