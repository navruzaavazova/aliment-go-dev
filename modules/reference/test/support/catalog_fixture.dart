/// Каталог в форме ответа `/catalog`: названия — наши заглушки, не каталог
/// клиента. Поля, которые клиент не маппит, — как в контракте.
Map<String, dynamic> catalogItemJson(
  String id,
  String title, {
  bool hasTemplate = true,
  String category = 'base_petitions',
  String? responseTerm = '16 рабочих дней',
  String? whenToSubmit,
  String? addressee = 'osp',
}) => {
  'id': id,
  'title': title,
  'category': category,
  'addressee': addressee,
  'addressee_variants': null,
  'applicable_when': 'always',
  'not_applicable_when': null,
  'required_fields': ['creditor.full_name'],
  'optional_blocks': <String>[],
  'has_template': hasTemplate,
  'version': 1,
  'purpose': 'Зачем: $title',
  'how_to_submit': 'Лично или почтой',
  'response_term': responseTerm,
  'when_to_submit': whenToSubmit,
};

final catalogJson = <String, dynamic>{
  'version': 'v1',
  'items': [
    catalogItemJson(
      'req_ip_status_info',
      'Запрос о ходе исполнительного производства',
    ),
    catalogItemJson('pet_travel_ban', 'Ходатайство о запрете выезда'),
    catalogItemJson(
      'complaint_osp_head',
      'Жалоба начальнику ОСП',
      hasTemplate: false,
      category: 'complaints',
      responseTerm: null,
      whenToSubmit: 'Если на ходатайства нет ответа',
    ),
  ],
  'groups': [
    {
      'code': 'base_petitions',
      'title': 'Базовый алгоритм — ходатайства',
      'template_ids': ['pet_travel_ban', 'req_ip_status_info'],
    },
    {
      'code': 'complaints',
      'title': 'Базовый алгоритм — жалобы',
      'template_ids': ['complaint_osp_head', 'pet_travel_ban'],
    },
  ],
};
