import 'package:flutter/material.dart';
import 'package:ui_kit/badges/submit_badge.dart';
import 'package:ui_kit/badges/wait_badge.dart';
import 'package:ui_kit/buttons/site_button.dart';
import 'package:ui_kit/cards/step_alternatives.dart';
import 'package:ui_kit/cards/step_card.dart';
import 'package:ui_kit/cards/step_checklist.dart';
import 'package:ui_kit/cards/step_note.dart';
import 'package:ui_kit/feedback/calm_state.dart';
import 'package:ui_kit/gallery/gallery_section.dart';
import 'package:ui_kit/lists/doc_row.dart';
import 'package:ui_kit/theme/alg_icons.dart';

/// Секция «Шаг спецблока» (AG-0038, D74, макет AG-0035, П5–П7, П9): два
/// вида срока, плашки юриста и госпошлины, чек-лист, «Открыть сайт», выбор
/// «или» и состояние «Действий не требуется». Своя секция — чтобы снимок
/// AG-0037 не рос.
class StepDetailsSection extends StatelessWidget {
  const StepDetailsSection({super.key});

  static const StepNote _lawyer = StepNote(
    icon: AlgIcons.gavel,
    tone: StepNoteTone.lawyer,
    title: 'Нужна помощь юриста',
    text: 'Иск подаётся в суд. Перед подачей покажите его юристу.',
    linkLabel: 'Как найти юриста',
    onLink: _noop,
  );

  static const StepNote _stateFee = StepNote(
    icon: AlgIcons.payments,
    text:
        'Госпошлина — 3 000 ₽. Приложите квитанцию к иску, иначе суд '
        'оставит его без движения.',
  );

  static const StepChecklist _checklist = StepChecklist(
    title: 'Что приложить',
    items: <String>[
      'Копия ИП',
      'Все жалобы и ответы',
      'Доказательства нарушения',
      'Квитанция об оплате госпошлины',
    ],
  );

  static const List<StepAlternativeOption> _options = <StepAlternativeOption>[
    StepAlternativeOption(
      title: 'Административный иск об оспаривании расчёта',
      caption: 'Оспаривает постановление пристава',
      documents: <Widget>[
        DocRow(
          icon: AlgIcons.schedule,
          title: 'Административное исковое заявление',
        ),
      ],
    ),
    StepAlternativeOption(
      title: 'Иск об определении задолженности в твёрдой сумме',
      caption: 'Суд сам определит размер долга',
    ),
  ];

  @override
  Widget build(BuildContext context) => GallerySection(
    title: 'Шаг спецблока (AG-0038)',
    children: <Widget>[
      const GallerySpecimen(
        label: 'SubmitBadge — срок взыскателя, тон primary',
        child: Align(
          alignment: Alignment.centerLeft,
          child: SubmitBadge(label: 'Подать до 14 ноября'),
        ),
      ),
      const GallerySpecimen(
        label: 'StepCard — «Подать до»',
        child: StepCard(
          number: 4,
          blockLabel: '5.35.1 КоАП',
          title: 'Обжалуйте отказ в районном суде',
          caption: 'Срок в сутках — выходные считаются',
          badge: SubmitBadge(label: 'Подать до 14 ноября'),
        ),
      ),
      const GallerySpecimen(
        label: 'StepCard — «Ответ до» у ожидания',
        child: StepCard(
          number: 2,
          blockLabel: 'Арест и реализация',
          title: 'Дождитесь ответа пристава',
          caption: 'Рассмотрение и ответ пристава',
          badge: WaitBadge(label: 'Ответ до 4 декабря'),
        ),
      ),
      const GallerySpecimen(
        label: 'StepNote — юрист: жёлтый тинт, «Как найти юриста»',
        child: _lawyer,
      ),
      const GallerySpecimen(
        label: 'StepNote — госпошлина: нейтральная, без заголовка',
        child: _stateFee,
      ),
      const GallerySpecimen(
        label: 'StepCard — юрист, госпошлина, чек-лист',
        child: StepCard(
          number: 6,
          blockLabel: 'Адм. иск',
          title: 'Подайте административный иск о бездействии пристава',
          caption: 'В районный суд по месту ОСП',
          documents: <Widget>[
            DocRow(
              icon: AlgIcons.schedule,
              title: 'Административное исковое заявление',
            ),
          ],
          notes: <Widget>[_lawyer, _stateFee],
          checklist: _checklist,
        ),
      ),
      const GallerySpecimen(
        label: 'StepCard — инструкция с двумя сайтами',
        child: StepCard(
          number: 7,
          blockLabel: 'Расчёт задолженности',
          title: 'Проверьте индексацию сами',
          caption: 'Калькулятор индексации и таблица Росстата по СЗП',
          links: <Widget>[
            SiteButton(label: 'Калькулятор индексации', onTap: _noop),
            SiteButton(label: 'Зарплаты — Росстат', onTap: _noop),
          ],
          notes: <Widget>[
            StepNote(
              icon: AlgIcons.info,
              text: 'Срок давности — 3 года по каждой месячной просрочке.',
            ),
          ],
        ),
      ),
      const GallerySpecimen(
        label: 'StepCard — выбор пути «или», варианты свёрнуты',
        child: StepCard(
          number: 5,
          blockLabel: 'Расчёт задолженности',
          title: 'Обратитесь в суд',
          caption: 'Выберите один из двух путей',
          choice: StepAlternatives(options: _options, orLabel: 'или'),
          notes: <Widget>[_lawyer],
        ),
      ),
      const GallerySpecimen(
        label: 'CalmState — «Действий не требуется»',
        child: CalmState(
          title: 'Действий не требуется',
          text:
              'Производство окончено: долг погашен полностью. Подавать '
              'ничего не нужно.',
        ),
      ),
    ],
  );
}

void _noop() {}
