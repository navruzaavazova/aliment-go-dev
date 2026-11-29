import 'package:flutter/material.dart';
import 'package:ui_kit/badges/wait_badge.dart';
import 'package:ui_kit/cards/question_card.dart';
import 'package:ui_kit/cards/question_date_field.dart';
import 'package:ui_kit/cards/question_month_period_field.dart';
import 'package:ui_kit/cards/question_text_field.dart';
import 'package:ui_kit/cards/step_card.dart';
import 'package:ui_kit/gallery/gallery_section.dart';
import 'package:ui_kit/lists/block_row.dart';
import 'package:ui_kit/lists/doc_row.dart';
import 'package:ui_kit/sheets/block_sheet.dart';
import 'package:ui_kit/theme/alg_icons.dart';

/// Секция «Спецблоки» (AG-0037, D74, макет AG-0035): строки «Что ещё можно
/// сделать» в двух состояниях и шит блоков (AG-0051), переход в `StepCard`,
/// раскрытия S7 блока — дата, текст, «месяц и год» (Д-144).
/// Своя секция — чтобы снимки паттернов и карточек вопроса не росли.
class SpecialBlocksSection extends StatelessWidget {
  const SpecialBlocksSection({super.key});

  static const String _penalty =
      'Взыскивали ли вы уже неустойку за какой-либо период?';

  static const BlockRow _notStarted = BlockRow(
    title: 'Неустойка',
    subtitle: 'Взыскать неустойку за просрочку алиментов',
    state: BlockRowState.notStarted,
    onTap: _noop,
  );
  static const BlockRow _closed = BlockRow(
    title: '5.35.1 КоАП',
    subtitle: 'Нет оснований — нужно 3 месяца неуплаты',
    state: BlockRowState.closed,
    onTap: _noop,
  );

  /// Шит в деле с разделом «5.35.1 КоАП»: не начатые → закрытые (AG-0051).
  /// Тексты — банк v4.
  static const List<BlockSheetItem<String>> _sheetItems =
      <BlockSheetItem<String>>[
        BlockSheetItem(
          value: 'arrest_sale',
          title: 'Арест и реализация',
          subtitle: 'Арест авто или недвижимости, торги, оставить за собой',
        ),
        BlockSheetItem(
          value: 'debt_calc',
          title: 'Расчёт задолженности',
          subtitle: 'Проверить или оспорить расчёт пристава',
        ),
        BlockSheetItem(
          value: 'penalty',
          title: 'Неустойка',
          subtitle: 'Взыскать неустойку за просрочку алиментов',
        ),
        BlockSheetItem(
          value: 'uk_157',
          title: '157 УК',
          subtitle: 'Нет оснований для привлечения.',
          isClosed: true,
        ),
      ];

  /// Конец списка: закрытые с длинной причиной — без многоточия.
  static const List<BlockSheetItem<String>> _longReasonItems =
      <BlockSheetItem<String>>[
        BlockSheetItem(
          value: 'tds_change',
          title: 'Изменение формы на ТДС',
          subtitle: 'Алименты в твёрдой сумме вместо доли',
        ),
        BlockSheetItem(
          value: 'spouse_share',
          title: 'Выдел доли',
          subtitle:
              'Это имущество не является совместно нажитым. Выделить долю '
              'нельзя.',
          isClosed: true,
        ),
        BlockSheetItem(
          value: 'deal_challenge',
          title: 'Оспаривание сделки',
          subtitle:
              'Срок исковой давности (3 года) истек. Оспорить сделку '
              'не получится.',
          isClosed: true,
        ),
      ];

  @override
  Widget build(BuildContext context) => GallerySection(
    title: 'Спецблоки (AG-0037)',
    children: <Widget>[
      const GallerySpecimen(
        label: 'BlockRow — не начат: пояснение и шеврон',
        child: _notStarted,
      ),
      const GallerySpecimen(
        label: 'BlockRow — закрыт: приглушено, причина, «Пройти заново»',
        child: _closed,
      ),
      const GallerySpecimen(
        label: 'BlockSheet — не начатые, затем закрытые (AG-0051)',
        child: BlockSheet<String>(
          title: 'Что ещё можно сделать',
          items: _sheetItems,
          onSelected: _noopId,
          onClose: _noop,
          closeSemanticsLabel: 'Закрыть',
        ),
      ),
      const GallerySpecimen(
        label: 'BlockSheet — конец списка: длинная причина закрытия',
        child: BlockSheet<String>(
          title: 'Что ещё можно сделать',
          items: _longReasonItems,
          onSelected: _noopId,
          onClose: _noop,
          closeSemanticsLabel: 'Закрыть',
        ),
      ),
      const GallerySpecimen(
        label: 'StepCard — шаг спецблока: без метки, блок назван в разделе',
        child: StepCard(
          number: 5,
          title: 'Подайте заявление об объявлении розыска',
          caption: '2 документа · лично или почтой',
          documents: <Widget>[
            DocRow(
              icon: AlgIcons.description,
              title: 'Заявление об объявлении розыска',
            ),
          ],
          badge: WaitBadge(label: 'Ответ до 24 ноября'),
        ),
      ),
      const GallerySpecimen(
        label: 'StepCard — «Перейти к блоку»: тинт primary на всю ширину',
        child: StepCard(
          number: 3,
          title: 'Должник уже привлекался по 5.35.1 — можно заявлять по 157 УК',
          caption: 'Повторная неуплата после административного наказания',
          goToLabel: 'Перейти к блоку «157 УК»',
          onGoTo: _noop,
        ),
      ),
      GallerySpecimen(label: 'Раскрытие «дата» — пусто', child: _DateCard()),
      const GallerySpecimen(
        label: 'Раскрытие «дата» — заполнено',
        child: _DateCard(value: '12.08.2026'),
      ),
      const GallerySpecimen(
        label: 'Раскрытие «дата» — ошибка',
        child: _DateCard(value: '12.08', error: 'Укажите дату'),
      ),
      const GallerySpecimen(
        label: 'Раскрытие «текст» под «Другое» — пусто',
        child: _TextCard(),
      ),
      const GallerySpecimen(
        label: 'Раскрытие «текст» — заполнено',
        child: _TextCard(value: 'Не учли выплаты за июль и август'),
      ),
      const GallerySpecimen(
        label: 'Раскрытие «текст» — ошибка',
        child: _TextCard(error: 'Опишите ошибку'),
      ),
      GallerySpecimen(label: 'Период «месяц и год» — пусто', child: _Month()),
      const GallerySpecimen(
        label: 'Период «месяц и год» — заполнено',
        child: _Month(from: '03.2024', to: '12.2025'),
      ),
      const GallerySpecimen(
        label: 'Период «месяц и год» — «По сегодня»',
        child: _Month(from: '03.2024', isToToday: true),
      ),
      const GallerySpecimen(
        label: 'Период «месяц и год» — ошибка: конец раньше начала',
        child: _Month(
          from: '12.2025',
          to: '03.2024',
          error: 'Раньше начала периода',
        ),
      ),
      const GallerySpecimen(
        label: 'Карточка вопроса с периодом «месяц и год»',
        child: QuestionCard(
          number: 2,
          question: _penalty,
          kind: QuestionCardKind.single,
          options: <QuestionCardOption>[
            QuestionCardOption(
              label: 'Да, взыскивал(а). (Укажите, за какой период)',
              isSelected: true,
            ),
            QuestionCardOption(label: 'Нет', isSelected: false),
          ],
          isUnknown: false,
          onOptionTap: _noopOption,
          onUnknownTap: _noop,
          unknown: QuestionCardUnknown.none,
          followUpIndex: 0,
          followUp: QuestionMonthPeriodField(
            from: '03.2024',
            to: '12.2025',
            onFromChanged: _noopText,
            onToChanged: _noopText,
            onToTodayChanged: _noopBool,
          ),
        ),
      ),
    ],
  );
}

void _noop() {}
void _noopId(String _) {}
void _noopOption(int _) {}
void _noopText(String _) {}

/// Вопрос с раскрытием «дата» под «Да (укажите дату)».
class _DateCard extends StatelessWidget {
  const _DateCard({this.value = '', this.error});

  final String value;
  final String? error;

  @override
  Widget build(BuildContext context) => QuestionCard(
    number: 2,
    question:
        'Привлекался ли должник к административной ответственности по ст. '
        '5.35.1 за последний год?',
    kind: QuestionCardKind.single,
    options: const <QuestionCardOption>[
      QuestionCardOption(label: 'Да (укажите дату)', isSelected: true),
      QuestionCardOption(label: 'Нет', isSelected: false),
    ],
    isUnknown: false,
    onOptionTap: _noopOption,
    onUnknownTap: _noop,
    followUpIndex: 0,
    followUp: QuestionDateField(
      title: 'Дата постановления',
      value: value,
      onChanged: _noopText,
      errorText: error,
    ),
  );
}

/// `multi` с текстом под «Другое».
class _TextCard extends StatelessWidget {
  const _TextCard({this.value = '', this.error});

  final String value;
  final String? error;

  @override
  Widget build(BuildContext context) => QuestionCard(
    number: 2,
    question: 'В чём именно ошибка?',
    kind: QuestionCardKind.multi,
    options: const <QuestionCardOption>[
      QuestionCardOption(label: 'Арифметические ошибки', isSelected: false),
      QuestionCardOption(label: 'Другое (свободный текст)', isSelected: true),
    ],
    isUnknown: false,
    onOptionTap: _noopOption,
    onUnknownTap: _noop,
    unknown: QuestionCardUnknown.none,
    followUpIndex: 1,
    followUp: QuestionTextField(
      value: value,
      onChanged: _noopText,
      maxLength: 300,
      errorText: error,
    ),
  );
}

/// Период «месяц и год» отдельно от карточки — состояния Д-144.
class _Month extends StatelessWidget {
  const _Month({
    this.from = '',
    this.to = '',
    this.isToToday = false,
    this.error,
  });

  final String from;
  final String to;
  final bool isToToday;
  final String? error;

  @override
  Widget build(BuildContext context) => QuestionMonthPeriodField(
    from: from,
    to: to,
    onFromChanged: _noopText,
    onToChanged: _noopText,
    isToToday: isToToday,
    onToTodayChanged: _noopBool,
    errorText: error,
    isToError: error != null,
  );
}

void _noopBool(bool _) {}
