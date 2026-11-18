/// Банк вопросов в форме ответа `/question-bank`: формулировки — наши
/// заглушки, не банк клиента.
const questionBankJson = <String, dynamic>{
  'version': 'v1',
  'questions': [
    {
      'id': 'q5_1',
      'block': 'debtor',
      'text': 'Работает ли должник официально?',
      'type': 'single',
      'options': [
        {'value': 'employed', 'label': 'Да, официально'},
        {'value': 'unemployed', 'label': 'Нет'},
        {'value': 'unknown', 'label': 'Не знаю'},
      ],
      'field': 'debtor_profile.employment',
      'ask_when': 'always',
    },
    {
      'id': 'q7_2',
      'block': 'bailiff',
      'text': 'Что уже сделал пристав?',
      'type': 'multi',
      'options': [
        {'value': 'no_search', 'label': 'Не объявлял розыск'},
        {'value': 'no_arrest', 'label': 'Не арестовывал счета'},
      ],
      'field': 'bailiff_work.problems',
      'ask_when': 'if:enforcement.status==active',
    },
    {
      'id': 'q9_1',
      'block': 'debt',
      'text': 'Какой сейчас долг?',
      'type': 'number',
      'options': <Object>[],
      'field': 'debt.amount',
      'ask_when': 'always',
    },
  ],
};

/// Вопросы группы 2 (D66): три новых вида карточки — поля, раскрытие,
/// исключающий вариант. Формулировки — заглушки.
const questionBankGroup2Json = <String, dynamic>{
  'version': 'v2',
  'questions': [
    {
      'id': 'q5_7',
      'block': 'debtor',
      'text': 'Работодатель',
      'type': 'fields',
      'options': <Object>[],
      'fields': [
        {'key': 'name', 'label': 'Название', 'required': true},
        {'key': 'address', 'label': 'Адрес', 'required': false},
      ],
      'follow_up': null,
      'field': 'debtor.employer',
      'ask_when': 'if:debtor_profile.employment==official',
    },
    {
      'id': 'q5_9',
      'block': 'debtor',
      'text': 'Уходил ли должник на больничный?',
      'type': 'single',
      'options': [
        {'value': 'yes', 'label': 'Да'},
        {'value': 'no', 'label': 'Нет'},
      ],
      'follow_up': {'on_value': 'yes', 'type': 'year_period'},
      'field': 'debtor_profile.sick_leave',
      'ask_when': 'if:debtor_profile.employment==official',
    },
    {
      'id': 'q5_13',
      'block': 'debtor',
      'text': 'Что из этого относится к должнику?',
      'type': 'multi',
      'options': [
        {'value': 'driving_main_income', 'label': 'Основной доход — права'},
        {'value': 'none', 'label': 'Ничего из этого', 'exclusive': true},
      ],
      'field': 'debtor_profile.license_exceptions',
      'ask_when': 'if:debtor_profile.drives_car==yes',
    },
  ],
};

/// Банк со спецблоками (D74): блоки не по `order`, `show_if`, раскрытия
/// `month_period`, `date` и `text` у `multi`, вопрос `on_reply` (D75).
/// Формулировки — заглушки.
const questionBankBlocksJson = <String, dynamic>{
  'version': 'v2',
  'questions': [
    {
      'id': 'q4_1',
      'block': 'search',
      'text': 'В розыске?',
      'type': 'single',
      'options': [
        {'value': 'yes', 'label': 'Да'},
        {'value': 'no', 'label': 'Нет'},
      ],
      'field': 'debtor_profile.wanted',
      'ask_when': 'in_block',
    },
    {
      'id': 'q4_2',
      'block': 'search',
      'text': 'Скрывается?',
      'type': 'single',
      'options': [
        {'value': 'self_hiding', 'label': 'Да'},
        {'value': 'no', 'label': 'Нет'},
      ],
      'field': 'debtor_profile.hiding_signs',
      'show_if': {
        'question_id': 'q4_1',
        'values': ['no'],
      },
      'ask_when': 'in_block',
    },
    {
      'id': 'q14_2',
      'block': 'penalty',
      'text': 'Взыскивали неустойку?',
      'type': 'single',
      'options': [
        {'value': 'yes', 'label': 'Да'},
        {'value': 'no', 'label': 'Нет'},
      ],
      'follow_up': {
        'on_value': 'yes',
        'type': 'month_period',
        'label': 'Период',
      },
      'field': 'liability.penalty_claimed',
      'ask_when': 'in_block',
    },
    {
      'id': 'q15_2',
      'block': 'penalty',
      'text': 'Привлекался?',
      'type': 'single',
      'options': [
        {'value': 'yes', 'label': 'Да'},
        {'value': 'no', 'label': 'Нет'},
      ],
      'follow_up': {'on_value': 'yes', 'type': 'date'},
      'field': 'blocks.penalty.liable',
      'ask_when': 'in_block',
    },
    {
      'id': 'q13_2',
      'block': 'penalty',
      'text': 'В чём ошибка?',
      'type': 'multi',
      'options': [
        {'value': 'arithmetic', 'label': 'Арифметика'},
        {'value': 'other', 'label': 'Другое'},
      ],
      'follow_up': {'on_value': 'other', 'type': 'text', 'max_length': 120},
      'field': 'blocks.penalty.errors',
      'ask_when': 'in_block',
    },
    {
      'id': 'q14_3',
      'block': 'penalty',
      'text': 'Что ответил пристав?',
      'type': 'single',
      'options': [
        {'value': 'yes', 'label': 'Да'},
        {'value': 'no', 'label': 'Нет'},
      ],
      'field': 'blocks.penalty.reply',
      'ask_when': 'on_reply',
    },
  ],
  'blocks': [
    {
      'id': 'penalty',
      'title': 'Неустойка',
      'hint': 'Взыскать неустойку',
      'order': 2,
      'closed_reasons': <Object>[],
      'checklists': [
        {
          'id': 'penalty_docs',
          'items': ['Расчёт'],
        },
      ],
    },
    {
      'id': 'search',
      'title': 'Розыск',
      'hint': 'Объявить розыск',
      'order': 1,
      'closed_reasons': [
        {'code': 'not_hiding', 'text': 'Не нужен.'},
      ],
      'checklists': <Object>[],
    },
  ],
};
