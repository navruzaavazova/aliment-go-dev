import 'package:flutter/material.dart';
import 'package:ui_kit/badges/wait_badge.dart';
import 'package:ui_kit/cards/explanation_card.dart';
import 'package:ui_kit/cards/metric_strip.dart';
import 'package:ui_kit/cards/plan_skeleton.dart';
import 'package:ui_kit/cards/question_card.dart';
import 'package:ui_kit/cards/requirements_card.dart';
import 'package:ui_kit/cards/step_card.dart';
import 'package:ui_kit/cards/summary_card.dart';
import 'package:ui_kit/cards/warning_card.dart';
import 'package:ui_kit/chips/rule_chips.dart';
import 'package:ui_kit/gallery/gallery_section.dart';
import 'package:ui_kit/lists/doc_row.dart';
import 'package:ui_kit/theme/alg_icons.dart';

/// Секция «Доменные паттерны» (design.md §5.2): паттерны экранов, которые
/// попали в кит вместе с фичей: вход (AG-0006), ожидание S6 (AG-0013),
/// вопросы S7 (AG-0014), план S8 (AG-0015).
class PatternsSection extends StatelessWidget {
  const PatternsSection({super.key});

  static const String _length = 'От 8 символов';
  static const String _digit = 'Есть цифра';
  static const String _capital = 'Желательно — заглавная';

  static const String _employment = 'Чем занимается должник?';
  static const String _known = 'Что известно о должнике?';

  static const List<QuestionCardOption> _employmentOptions =
      <QuestionCardOption>[
        QuestionCardOption(label: 'Работает официально', isSelected: false),
        QuestionCardOption(label: 'Работает неофициально', isSelected: true),
        QuestionCardOption(label: 'ИП или директор фирмы', isSelected: false),
        QuestionCardOption(label: 'Не работает', isSelected: false),
      ];

  static const List<QuestionCardOption> _employmentUnanswered =
      <QuestionCardOption>[
        QuestionCardOption(label: 'Работает официально', isSelected: false),
        QuestionCardOption(label: 'Работает неофициально', isSelected: false),
        QuestionCardOption(label: 'ИП или директор фирмы', isSelected: false),
        QuestionCardOption(label: 'Не работает', isSelected: false),
      ];

  static void _noop() {}

  static void _noopOption(int _) {}

  @override
  Widget build(BuildContext context) => const GallerySection(
    title: 'Доменные паттерны',
    children: <Widget>[
      GallerySpecimen(
        label: 'RuleChips — до ввода: всё нейтральное, красного нет',
        child: RuleChips(
          rules: <RuleChipItem>[
            RuleChipItem(label: _length, isMet: false),
            RuleChipItem(label: _digit, isMet: false),
            RuleChipItem(label: _capital, isMet: false, isRequired: false),
          ],
        ),
      ),
      GallerySpecimen(
        label: 'RuleChips — обязательные выполнены: done с галкой',
        child: RuleChips(
          rules: <RuleChipItem>[
            RuleChipItem(label: _length, isMet: true),
            RuleChipItem(label: _digit, isMet: true),
            RuleChipItem(label: _capital, isMet: false, isRequired: false),
          ],
        ),
      ),
      GallerySpecimen(
        label: 'RuleChips — необязательное выполнено: нейтральное с галкой',
        child: RuleChips(
          rules: <RuleChipItem>[
            RuleChipItem(label: _length, isMet: true),
            RuleChipItem(label: _digit, isMet: true),
            RuleChipItem(label: _capital, isMet: true, isRequired: false),
          ],
        ),
      ),
      GallerySpecimen(
        label: 'DocRow — иконка 18 и название, высота 40',
        child: DocRow(
          icon: AlgIcons.gavel,
          title: 'Исполнительный лист или судебный приказ',
        ),
      ),
      GallerySpecimen(
        label: 'DocRow — с подписью под названием (AG-0022)',
        child: DocRow(
          icon: AlgIcons.description,
          title: 'Заявление о ходе исполнительного производства',
          caption: 'Из плана · шаг 2',
        ),
      ),
      GallerySpecimen(
        label: 'RequirementsCard — капс и три DocRow на стекле',
        child: RequirementsCard(
          title: 'Понадобится под рукой',
          items: <RequirementItem>[
            RequirementItem(
              icon: AlgIcons.gavel,
              title: 'Исполнительный лист или судебный приказ',
            ),
            RequirementItem(
              icon: AlgIcons.person,
              title: 'ФИО и дата рождения должника',
            ),
            RequirementItem(
              icon: AlgIcons.receipt,
              title: 'Номер производства, если оно возбуждено',
            ),
          ],
        ),
      ),
      GallerySpecimen(
        label: 'PlanSkeleton — ожидание разбора S6: три шага, третий приглушён',
        child: PlanSkeleton(),
      ),
      GallerySpecimen(
        label: 'QuestionCard — один ответ: радио-строки и «Не знаю» ссылкой',
        child: QuestionCard(
          number: 1,
          question: _employment,
          kind: QuestionCardKind.single,
          options: _employmentOptions,
          isUnknown: false,
          onOptionTap: _noopOption,
          onUnknownTap: _noop,
          onChooseTap: _noop,
        ),
      ),
      GallerySpecimen(
        label: 'QuestionCard — несколько ответов: чекбоксы и подпись',
        child: QuestionCard(
          number: 2,
          question: _known,
          kind: QuestionCardKind.multi,
          options: <QuestionCardOption>[
            QuestionCardOption(label: 'Ездит на автомобиле', isSelected: true),
            QuestionCardOption(
              label: 'Вступил в новый брак',
              isSelected: false,
            ),
            QuestionCardOption(
              label: 'Есть недвижимость или доля в фирме',
              isSelected: false,
            ),
          ],
          isUnknown: false,
          onOptionTap: _noopOption,
          onUnknownTap: _noop,
          onChooseTap: _noop,
        ),
      ),
      GallerySpecimen(
        label: 'QuestionCard — отмечено «Не знаю»: варианты гаснут, «Выбрать»',
        child: QuestionCard(
          number: 1,
          question: _employment,
          kind: QuestionCardKind.single,
          options: _employmentUnanswered,
          isUnknown: true,
          onOptionTap: _noopOption,
          onUnknownTap: _noop,
          onChooseTap: _noop,
        ),
      ),
      GallerySpecimen(
        label: 'QuestionCard — тип без поля: пояснение и только «Не знаю»',
        child: QuestionCard(
          number: 3,
          question: 'Какой сейчас долг по алиментам?',
          kind: QuestionCardKind.unsupported,
          options: <QuestionCardOption>[],
          isUnknown: false,
          onOptionTap: _noopOption,
          onUnknownTap: _noop,
          onChooseTap: _noop,
        ),
      ),
      GallerySpecimen(
        label: 'SummaryCard — резюме плана и три метрики; «—» приглушён',
        child: SummaryCard(
          text:
              'Базовый комплекс подан 18 сентября. Пока идёт срок ответа, '
              'новые ходатайства подавать рано.',
          metrics: <MetricItem>[
            MetricItem(value: '3', label: 'шага'),
            MetricItem(value: '—', label: 'документов', isMuted: true),
            MetricItem(value: '12 окт.', label: 'срок ответа', isAccent: true),
          ],
        ),
      ),
      GallerySpecimen(
        label: 'WarningCard — предупреждения плана с gavel',
        child: WarningCard(
          items: <String>[
            'Заявление по ст. 5.35.1 КоАП обязательно — долг больше двух '
                'месяцев.',
          ],
        ),
      ),
      GallerySpecimen(
        label: 'ExplanationCard — капс-заголовок и текст',
        child: ExplanationCard(
          title: 'Почему останавливаемся',
          text:
              'Для взыскания за рубежом нужны другие правила, в приложении '
              'их нет.',
        ),
      ),
      GallerySpecimen(
        label:
            'StepCard — шаг с документами: готов, нужны данные, без шаблона, '
            'подан (AG-0022)',
        child: StepCard(
          number: 1,
          title: 'Подайте базовые ходатайства — все сразу',
          caption: '5 документов · одним визитом · штамп на каждом',
          documents: <Widget>[
            DocRow.ready(
              title: 'Заявление о ходе производства',
              onTap: _noop,
              onDownload: _noop,
            ),
            DocRow.submitted(
              title: 'Выявление имущества и доходов',
              statusLabel: 'Подано',
              onTap: _noop,
            ),
            DocRow.missing(
              title: 'Арест счетов и имущества',
              statusLabel: 'Нужны данные',
              onTap: _noop,
            ),
            DocRow(icon: AlgIcons.description, title: 'Жалоба начальнику ОСП'),
          ],
        ),
      ),
      GallerySpecimen(
        label:
            'StepCard — скачивание: спиннер в строке, остальные download '
            'неактивны (AG-0017)',
        child: StepCard(
          number: 1,
          title: 'Подайте базовые ходатайства — все сразу',
          caption: '2 документа · одним визитом',
          documents: <Widget>[
            DocRow.ready(
              title: 'Заявление о ходе производства',
              onTap: _noop,
              onDownload: null,
              isDownloading: true,
            ),
            DocRow.ready(
              title: 'Выявление имущества и доходов',
              onTap: _noop,
              onDownload: null,
            ),
          ],
        ),
      ),
      GallerySpecimen(
        label: 'StepCard — ожидание: бейдж срока ответа',
        child: StepCard(
          number: 1,
          title: 'Дождитесь ответа пристава',
          caption: '16 раб. дней с вручения',
          badge: WaitBadge(label: 'Ответ до 12 октября'),
        ),
      ),
      GallerySpecimen(
        label: 'StepCard — «потом»: нейтральный номер',
        child: StepCard(
          number: 4,
          title: 'Проверьте должника в сервисе «Розыск» ФССП',
          caption: 'Раз в неделю · без документов · 5 минут',
          isMuted: true,
        ),
      ),
      GallerySpecimen(
        label:
            'StepCard — шаг-ветка: плашка условия и «Пришёл ответ» (AG-0034)',
        child: StepCard(
          number: 3,
          title: 'Обжалуйте отписку',
          caption: 'Жалоба начальнику ОСП',
          condition: 'Если пришла отписка или срок ответа истёк',
          documents: <Widget>[
            DocRow.ready(
              title: 'Жалоба начальнику ОСП',
              onTap: _noop,
              onDownload: _noop,
            ),
          ],
          actionLabel: 'Пришёл ответ',
          onAction: _noop,
        ),
      ),
      GallerySpecimen(
        label: 'StepCard — действие с иконкой: смена статуса (AG-0048)',
        child: StepCard(
          number: 3,
          title: 'Подайте заявление о возбуждении производства по дубликату',
          caption:
              'Дальше — как при статусе «Не возбуждено»: дубликат и '
              'заявление — в ОСП',
          actionLabel: 'Изменить статус на «Не возбуждено»',
          actionIcon: AlgIcons.swapHoriz,
          onAction: _noop,
        ),
      ),
    ],
  );
}
