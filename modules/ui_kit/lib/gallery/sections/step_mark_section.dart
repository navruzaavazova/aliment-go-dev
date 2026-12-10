import 'package:flutter/material.dart';
import 'package:ui_kit/cards/step_card.dart';
import 'package:ui_kit/cards/step_mark.dart';
import 'package:ui_kit/cards/step_note.dart';
import 'package:ui_kit/gallery/gallery_section.dart';
import 'package:ui_kit/theme/alg_icons.dart';

/// Секция «Шаг-отметка» (AG-0054, SPEC §1, §3, §8): `StepMark` в трёх видах,
/// `StepCard` со слотом `mark` под плашкой шага и плашка «Срок по закону —
/// до …» (`not_before`). Своя секция — снимки AG-0047 не растут.
class StepMarkSection extends StatelessWidget {
  const StepMarkSection({super.key});

  static const String _caption = 'Вы отметили';
  static const String _mark = 'Отметить';
  static const String _change = 'Изменить отметку';

  static const List<StepMarkAnswer> _arrest = <StepMarkAnswer>[
    StepMarkAnswer(
      question: 'Арест наложен?',
      answer: 'Дата наложения ареста: 14.11.2026',
    ),
    StepMarkAnswer(question: 'Оценка проведена?', answer: 'Да'),
    StepMarkAnswer(question: 'Согласны ли вы с оценкой?', answer: 'Нет'),
  ];

  static void _noop() {}

  @override
  Widget build(BuildContext context) => const GallerySection(
    title: 'Шаг-отметка (AG-0054)',
    children: <Widget>[
      GallerySpecimen(
        label: 'StepMark — ответов нет: кнопка «Отметить»',
        child: StepMark(
          answers: <StepMarkAnswer>[],
          label: _mark,
          icon: AlgIcons.factCheck,
          caption: _caption,
          onTap: _noop,
        ),
      ),
      GallerySpecimen(
        label: 'StepMark — ответы и «Изменить отметку»',
        child: StepMark(
          answers: _arrest,
          label: _change,
          icon: AlgIcons.edit,
          caption: _caption,
          onTap: _noop,
        ),
      ),
      GallerySpecimen(
        label: 'StepMark — только чтение (завершённое дело): без кнопки',
        child: StepMark(
          answers: <StepMarkAnswer>[
            StepMarkAnswer(
              question: 'Отметьте, что пришло',
              answer: 'Уголовное дело возбуждено / направлено в суд',
            ),
          ],
          label: _change,
          icon: AlgIcons.edit,
          caption: _caption,
        ),
      ),
      GallerySpecimen(
        label: 'StepCard с mark — плашка шага над кнопкой (157 УК, «Не знаю»)',
        child: StepCard(
          number: 3,
          title: 'Отметьте, что пришло',
          caption: 'Отметьте ответ на заявление — план покажет следующий шаг',
          notes: <Widget>[
            StepNote(
              icon: AlgIcons.info,
              text:
                  'Запросите сведения в суде или у пристава: копию приговора '
                  'обязан направить суд.',
            ),
          ],
          mark: StepMark(
            answers: <StepMarkAnswer>[
              StepMarkAnswer(
                question: 'Отметьте, что пришло',
                answer: 'Не знаю',
              ),
            ],
            label: _change,
            icon: AlgIcons.edit,
            caption: _caption,
            onTap: _noop,
          ),
        ),
      ),
      GallerySpecimen(
        label: 'StepNote — «Срок по закону — до …» (not_before) первой плашкой',
        child: StepCard(
          number: 4,
          title: 'Подайте жалобу начальнику ОСП',
          caption: 'Жалоба на бездействие в неналожении ареста (ст. 80 ФЗ-229)',
          notes: <Widget>[
            StepNote(
              icon: AlgIcons.hourglassTop,
              title: 'Срок по закону — до 9 декабря',
              text: 'Срок ещё не истёк, но подать жалобу можно.',
            ),
          ],
        ),
      ),
    ],
  );
}
