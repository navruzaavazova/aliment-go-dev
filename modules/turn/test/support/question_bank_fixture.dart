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
