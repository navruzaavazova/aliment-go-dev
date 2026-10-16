import 'package:flutter/material.dart';
import 'package:ui_kit/cards/question_card.dart';
import 'package:ui_kit/cards/question_year_period_field.dart';
import 'package:ui_kit/gallery/gallery_section.dart';

/// Секция «Карточка вопроса S7» — три вида AG-0027 (D66) во всех состояниях
/// макета: пусто · заполнено · «не знаю» · ошибка. Своя, а не в «Доменных
/// паттернах», чтобы снимок паттернов не рос с каждой фичей (как
/// `SubmissionCardsSection`).
class QuestionCardsSection extends StatelessWidget {
  const QuestionCardsSection({super.key});

  static void _noop() {}
  static void _noopOption(int _) {}
  static void _noopField(int _, String _) {}
  static void _noopText(String _) {}
  static void _noopBool(bool _) {}

  static const String _employer = 'Работодатель — название, адрес';
  static const String _sickLeave = 'Уходил ли должник на больничный?';
  static const String _exceptions = 'Что из этого относится к должнику?';

  static const String _nameHint = 'ООО «Ромашка»';
  static const String _addressHint = 'Город, улица, дом';
  static const String _fieldError = 'Заполните поле или нажмите «Не знаю»';

  static const int _followUpIndex = 0;

  static List<QuestionCardField> _employerFields({
    String name = '',
    String address = '',
    String? nameError,
  }) => <QuestionCardField>[
    QuestionCardField(
      label: 'Название',
      value: name,
      hint: _nameHint,
      errorText: nameError,
    ),
    QuestionCardField(
      label: 'Адрес · необязательно',
      value: address,
      hint: _addressHint,
    ),
  ];

  static List<QuestionCardOption> _yesNo({String? selected}) =>
      <QuestionCardOption>[
        for (final label in const ['Да', 'Нет', 'Не знаю'])
          QuestionCardOption(label: label, isSelected: label == selected),
      ];

  static List<QuestionCardOption> _exceptionOptions({
    Set<int> selected = const {},
    bool isNoneSelected = false,
  }) => <QuestionCardOption>[
    for (final (index, label) in const [
      'Должник живет в местности с плохой транспортной развязкой и '
          'автомобиль для должника – единственный источник обеспечения '
          'жизнедеятельности',
      'Основной доход — водительские права',
      'Должник Инвалид I или II группы',
      'Если на иждивении должника находится гражданин – инвалид 1 или 2 '
          'группы, либо ребенок инвалид, транспорт нужен из-за инвалидности',
    ].indexed)
      QuestionCardOption(label: label, isSelected: selected.contains(index)),
    QuestionCardOption(
      label: 'Ничего из этого',
      isSelected: isNoneSelected,
      isExclusive: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final employerEmpty = _employerFields();
    final unanswered = _yesNo();
    final yes = _yesNo(selected: 'Да');
    final exceptions = _exceptionOptions();

    return GallerySection(
      title: 'Карточка вопроса S7',
      children: <Widget>[
        GallerySpecimen(
          label: 'Поля — пусто',
          child: QuestionCard(
            number: 1,
            question: _employer,
            kind: QuestionCardKind.fields,
            options: const [],
            fields: employerEmpty,
            isUnknown: false,
            unknown: QuestionCardUnknown.toggle,
            onOptionTap: _noopOption,
            onFieldChanged: _noopField,
            onUnknownTap: _noop,
          ),
        ),
        GallerySpecimen(
          label: 'Поля — заполнено',
          child: QuestionCard(
            number: 1,
            question: _employer,
            kind: QuestionCardKind.fields,
            options: const [],
            fields: _employerFields(
              name: 'ООО «СтройМонтаж»',
              address: 'Москва, ул. Лесная, 5',
            ),
            isUnknown: false,
            unknown: QuestionCardUnknown.toggle,
            onOptionTap: _noopOption,
            onFieldChanged: _noopField,
            onUnknownTap: _noop,
          ),
        ),
        GallerySpecimen(
          label: 'Поля — «Не знаю»: поля очищены и выключены, галка',
          child: QuestionCard(
            number: 1,
            question: _employer,
            kind: QuestionCardKind.fields,
            options: const [],
            fields: employerEmpty,
            isUnknown: true,
            unknown: QuestionCardUnknown.toggle,
            onOptionTap: _noopOption,
            onFieldChanged: _noopField,
            onUnknownTap: _noop,
          ),
        ),
        GallerySpecimen(
          label: 'Поля — ошибка: обязательное поле пустое',
          child: QuestionCard(
            number: 1,
            question: _employer,
            kind: QuestionCardKind.fields,
            options: const [],
            fields: _employerFields(
              address: 'Москва, ул. Лесная, 5',
              nameError: _fieldError,
            ),
            isUnknown: false,
            unknown: QuestionCardUnknown.toggle,
            isError: true,
            onOptionTap: _noopOption,
            onFieldChanged: _noopField,
            onUnknownTap: _noop,
          ),
        ),
        GallerySpecimen(
          label: 'Раскрытие — пусто: «Не знаю» вариантом, без ссылки',
          child: QuestionCard(
            number: 2,
            question: _sickLeave,
            kind: QuestionCardKind.single,
            options: unanswered,
            isUnknown: false,
            unknown: QuestionCardUnknown.none,
            onOptionTap: _noopOption,
            onUnknownTap: _noop,
          ),
        ),
        GallerySpecimen(
          label: 'Раскрытие — «Да» и период годами',
          child: QuestionCard(
            number: 2,
            question: _sickLeave,
            kind: QuestionCardKind.single,
            options: yes,
            isUnknown: false,
            unknown: QuestionCardUnknown.none,
            followUpIndex: _followUpIndex,
            followUp: const QuestionYearPeriodField(
              from: '2022',
              to: '2024',
              onFromChanged: _noopText,
              onToChanged: _noopText,
              onToTodayChanged: _noopBool,
            ),
            onOptionTap: _noopOption,
            onUnknownTap: _noop,
          ),
        ),
        GallerySpecimen(
          label: 'Раскрытие — «Да», с года по сегодня (D67)',
          child: QuestionCard(
            number: 2,
            question: _sickLeave,
            kind: QuestionCardKind.single,
            options: yes,
            isUnknown: false,
            unknown: QuestionCardUnknown.none,
            followUpIndex: _followUpIndex,
            followUp: const QuestionYearPeriodField(
              from: '2022',
              to: '',
              isToToday: true,
              onFromChanged: _noopText,
              onToChanged: _noopText,
              onToTodayChanged: _noopBool,
            ),
            onOptionTap: _noopOption,
            onUnknownTap: _noop,
          ),
        ),
        GallerySpecimen(
          label: 'Раскрытие — «Не знаю»: раскрытия нет',
          child: QuestionCard(
            number: 2,
            question: _sickLeave,
            kind: QuestionCardKind.single,
            options: _yesNo(selected: 'Не знаю'),
            isUnknown: false,
            unknown: QuestionCardUnknown.none,
            onOptionTap: _noopOption,
            onUnknownTap: _noop,
          ),
        ),
        GallerySpecimen(
          label: 'Раскрытие — ошибка: период не годами',
          child: QuestionCard(
            number: 2,
            question: _sickLeave,
            kind: QuestionCardKind.single,
            options: yes,
            isUnknown: false,
            unknown: QuestionCardUnknown.none,
            isError: true,
            followUpIndex: _followUpIndex,
            followUp: const QuestionYearPeriodField(
              from: '2024',
              to: '2022',
              onFromChanged: _noopText,
              onToChanged: _noopText,
              onToTodayChanged: _noopBool,
              errorText:
                  'Годы — четыре цифры, не позже 2026. «С года» — не позже '
                  '«По год»',
            ),
            onOptionTap: _noopOption,
            onUnknownTap: _noop,
          ),
        ),
        GallerySpecimen(
          label: 'Раскрытие — ошибка: ответа нет',
          child: QuestionCard(
            number: 2,
            question: _sickLeave,
            kind: QuestionCardKind.single,
            options: unanswered,
            isUnknown: false,
            unknown: QuestionCardUnknown.none,
            isError: true,
            errorText: 'Выберите ответ',
            onOptionTap: _noopOption,
            onUnknownTap: _noop,
          ),
        ),
        GallerySpecimen(
          label: '«Ничего из этого» — пусто, исключающий за разделителем',
          child: QuestionCard(
            number: 3,
            question: _exceptions,
            kind: QuestionCardKind.multi,
            options: exceptions,
            isUnknown: false,
            unknown: QuestionCardUnknown.toggle,
            onOptionTap: _noopOption,
            onUnknownTap: _noop,
          ),
        ),
        GallerySpecimen(
          label: '«Ничего из этого» — заполнено: два варианта',
          child: QuestionCard(
            number: 3,
            question: _exceptions,
            kind: QuestionCardKind.multi,
            options: _exceptionOptions(selected: const {0, 2}),
            isUnknown: false,
            unknown: QuestionCardUnknown.toggle,
            onOptionTap: _noopOption,
            onUnknownTap: _noop,
          ),
        ),
        GallerySpecimen(
          label: '«Ничего из этого» — отмечено',
          child: QuestionCard(
            number: 3,
            question: _exceptions,
            kind: QuestionCardKind.multi,
            options: _exceptionOptions(isNoneSelected: true),
            isUnknown: false,
            unknown: QuestionCardUnknown.toggle,
            onOptionTap: _noopOption,
            onUnknownTap: _noop,
          ),
        ),
        GallerySpecimen(
          label: '«Ничего из этого» — «Не знаю»: варианты выключены',
          child: QuestionCard(
            number: 3,
            question: _exceptions,
            kind: QuestionCardKind.multi,
            options: exceptions,
            isUnknown: true,
            unknown: QuestionCardUnknown.toggle,
            onOptionTap: _noopOption,
            onUnknownTap: _noop,
          ),
        ),
        GallerySpecimen(
          label: '«Ничего из этого» — ошибка: ничего не отмечено',
          child: QuestionCard(
            number: 3,
            question: _exceptions,
            kind: QuestionCardKind.multi,
            options: exceptions,
            isUnknown: false,
            unknown: QuestionCardUnknown.toggle,
            isError: true,
            errorText: 'Отметьте вариант или «Ничего из этого»',
            onOptionTap: _noopOption,
            onUnknownTap: _noop,
          ),
        ),
      ],
    );
  }
}
