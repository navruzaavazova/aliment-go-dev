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
