import 'package:flutter/material.dart';
import 'package:ui_kit/badges/alg_status_tone.dart';
import 'package:ui_kit/badges/status_pill.dart';
import 'package:ui_kit/badges/wait_badge.dart';
import 'package:ui_kit/buttons/app_button.dart';
import 'package:ui_kit/cards/call_to_plan.dart';
import 'package:ui_kit/cards/case_card.dart';
import 'package:ui_kit/cards/case_card_skeleton.dart';
import 'package:ui_kit/cards/case_summary_card.dart';
import 'package:ui_kit/cards/metric_strip.dart';
import 'package:ui_kit/cards/now_card.dart';
import 'package:ui_kit/cards/summary_card.dart';
import 'package:ui_kit/gallery/gallery_section.dart';
import 'package:ui_kit/lists/collapsible_section_header.dart';
import 'package:ui_kit/lists/fact_list.dart';
import 'package:ui_kit/lists/fact_row.dart';
import 'package:ui_kit/lists/link_row.dart';
import 'package:ui_kit/lists/section_caps.dart';
import 'package:ui_kit/navigation/root_header.dart';
import 'package:ui_kit/theme/alg_icons.dart';

/// Секция «Дела» — S2 и S3 (AG-0029, `02 Дела`, `start-2a…2d`; AG-0030
/// `card-*`; AG-0045 `#kit`): карточка «Сейчас», карточка дела во всех состояниях и её
/// скелет, сводка, «Плана пока нет», секции плана и документов, факты. Своя, а не в «Доменных паттернах»: снимок
/// паттернов не растёт с каждой фичей.
class CasesSection extends StatelessWidget {
  const CasesSection({this.animate = true, super.key});

  /// Шиммер скелета; в снимках выключен.
  final bool animate;

  static void _noop() {}

  @override
  Widget build(BuildContext context) => GallerySection(
    title: 'Дела',
    children: <Widget>[
      const GallerySpecimen(
        label: 'RootHeader — «Мои дела» на S2, без «назад»',
        child: RootHeader(title: 'Мои дела'),
      ),
      const GallerySpecimen(
        label: 'NowCard regular — строка дела, tint-primary, «Ещё N» нет',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SectionCaps(title: 'Сейчас'),
            SizedBox(height: 8),
            NowCard(
              caseLabel: 'Пристав бездействует · Иванов П. А.',
              title: 'Подайте 2 готовых документа',
              text:
                  'Скачайте, подайте и отметьте дату — с неё начнём считать '
                  'срок.',
              action: AppButton(
                label: 'Скачать',
                onTap: _noop,
                size: ButtonSize.md50,
              ),
            ),
          ],
        ),
      ),
      const GallerySpecimen(
        label: 'NowCard regular — без пояснения (нужны данные, 0 готовых)',
        child: NowCard(
          caseLabel: 'Должник скрывает доход',
          title: 'Дозаполните 3 документа',
          action: AppButton(
            label: 'Дозаполнить',
            onTap: _noop,
            size: ButtonSize.md50,
          ),
        ),
      ),
      const GallerySpecimen(
        label:
            'NowCard urgent — стекло, border-error, строка дела над иконкой, '
            '«Ещё 1 дело»',
        child: NowCard(
          tone: NowCardTone.urgent,
          caseLabel: 'Производство не возбуждено · Петров К. И.',
          title: 'Подайте жалобу начальнику ОСП',
          text: 'Пристав не ответил в срок — срок вышел 30 сентября.',
          action: AppButton(
            label: 'Открыть жалобу',
            onTap: _noop,
            size: ButtonSize.md50,
          ),
          moreLabel: 'Ещё 1 дело требует действия',
          onMore: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'NowCard urgent — отказ: иконка mark_email_unread',
        child: NowCard(
          tone: NowCardTone.urgent,
          icon: AlgIcons.markEmailUnread,
          caseLabel: 'Пристав бездействует · Иванов П. А.',
          title: 'Подайте жалобу на отказ до 22 октября',
          text:
              'Пришёл отказ. Жалоба на отказ — в течение 10 рабочих дней. '
              'Документ добавлен в план.',
          action: AppButton(
            label: 'Открыть жалобу',
            onTap: _noop,
            size: ButtonSize.md50,
          ),
        ),
      ),
      const GallerySpecimen(
        label: 'NowCard — длинная строка дела: до 2 строк с многоточием',
        child: NowCard(
          tone: NowCardTone.urgent,
          icon: AlgIcons.gavel,
          caseLabel:
              'Заявление о возбуждении уголовного дела по статье 157 УК РФ '
              'в отношении должника · Константинопольский-Задунайский В. В.',
          title: 'Обратитесь к юристу',
          text: 'Ситуация выходит за рамки плана. Покажем, к кому обратиться.',
          action: AppButton(
            label: 'Что делать дальше',
            onTap: _noop,
            size: ButtonSize.md50,
          ),
        ),
      ),
      const GallerySpecimen(
        label:
            'Завершённые (AG-0031) — CollapsibleSectionHeader и CaseCard '
            'isMuted',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            CollapsibleSectionHeader(
              title: 'Завершённые',
              count: 2,
              isExpanded: true,
              onTap: _noop,
            ),
            CaseCard(
              title: 'Задолженность взыскана',
              subtitle: 'Кузнецов Р. М. · завершено 12 августа',
              status: StatusPill(
                label: 'Завершено',
                tone: AlgStatusTone.inProgress,
                size: StatusPillSize.s28,
              ),
              isCompact: true,
              isMuted: true,
              onTap: _noop,
              onLongPress: _noop,
            ),
          ],
        ),
      ),
      const GallerySpecimen(
        label: 'CaseCard полная · ждём ответ — прогресс, мета, «N подач»',
        child: CaseCard(
          title: 'Пристав бездействует',
          subtitle: 'Иванов П. А. · 3 подачи',
          status: WaitBadge(label: 'Ждём ответ'),
          progress: 5 / 13,
          metaStart: '5 из 13 рабочих дней',
          metaEnd: 'ответ до 12 октября',
          onTap: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'CaseCard полная · определение — «N из 10 суток»',
        child: CaseCard(
          title: 'Должник скрывает доход',
          subtitle: 'Петров К. И. · 2 подачи',
          status: StatusPill(
            label: 'Определение',
            tone: AlgStatusTone.deadEnd,
            size: StatusPillSize.s28,
          ),
          progress: 0.4,
          metaStart: '4 из 10 суток',
          metaEnd: 'жалобу до 15 октября',
          onTap: _noop,
        ),
      ),
      const GallerySpecimen(
        label:
            'CaseCard компактная — card-overdue, card-refusal, card-fields, '
            'card-ready, card-stale, card-stop',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            CaseCard(
              title: 'Производство не возбуждено',
              subtitle: 'Петров К. И. · ответа нет с 30 сентября',
              status: StatusPill(
                label: 'Срок вышел',
                tone: AlgStatusTone.deadEnd,
                size: StatusPillSize.s28,
              ),
              counters: <String>['1 жалоба', '2 ждут данных'],
              isCompact: true,
              isSubtitleError: true,
              hasErrorBorder: true,
              onTap: _noop,
            ),
            SizedBox(height: 10),
            CaseCard(
              title: 'Пристав бездействует',
              subtitle: 'Иванов П. А. · жалобу до 22 октября',
              status: StatusPill(
                label: 'Отказ',
                tone: AlgStatusTone.deadEnd,
                size: StatusPillSize.s28,
              ),
              isCompact: true,
              onTap: _noop,
            ),
            SizedBox(height: 10),
            CaseCard(
              title: 'Исполнительный лист не принят',
              subtitle: 'Белов С. Р. · 3 документа ждут данных',
              status: StatusPill(
                label: 'Нужны данные',
                tone: AlgStatusTone.needsUser,
                size: StatusPillSize.s28,
              ),
              counters: <String>['План устарел'],
              isCompact: true,
              onTap: _noop,
            ),
            SizedBox(height: 10),
            CaseCard(
              title: 'Долг растёт',
              subtitle: 'Орлов Д. В. · 5 документов не поданы',
              status: StatusPill(
                label: 'К подаче',
                tone: AlgStatusTone.done,
                size: StatusPillSize.s28,
              ),
              counters: <String>['2 ждут ответа'],
              isCompact: true,
              onTap: _noop,
            ),
            SizedBox(height: 10),
            CaseCard(
              title: 'Работодатель не удерживает',
              subtitle: 'Смирнов А. А. · факты изменились 18 сентября',
              status: StatusPill(
                label: 'План устарел',
                tone: AlgStatusTone.inProgress,
                size: StatusPillSize.s28,
              ),
              isCompact: true,
              onTap: _noop,
            ),
            SizedBox(height: 10),
            CaseCard(
              title: 'Должник за границей',
              subtitle: 'Козлов И. П. · дальше нужен юрист',
              status: StatusPill(
                label: 'Нужен юрист',
                tone: AlgStatusTone.deadEnd,
                size: StatusPillSize.s28,
              ),
              isCompact: true,
              onTap: _noop,
            ),
          ],
        ),
      ),
      const GallerySpecimen(
        label:
            'CaseCard компактная — card-analyzing, card-wait, card-draft, '
            'card-guest',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            CaseCard(
              title: 'Новое обстоятельство',
              subtitle: 'Фёдоров Н. С. · собираем план',
              status: StatusPill(
                label: 'Идёт разбор',
                tone: AlgStatusTone.inProgress,
                size: StatusPillSize.s28,
              ),
              isCompact: true,
              onTap: _noop,
            ),
            SizedBox(height: 10),
            CaseCard(
              title: 'Производство не возбуждено',
              subtitle: 'Петров К. И. · письма в пути · срок не идёт',
              status: WaitBadge(label: 'Ждём ответ'),
              isCompact: true,
              onTap: _noop,
            ),
            SizedBox(height: 10),
            CaseCard(
              title: 'Новое дело',
              subtitle: 'Сидоров А. В. · анкета 2 из 6 · плана нет',
              status: StatusPill(
                label: 'Черновик',
                tone: AlgStatusTone.inProgress,
                size: StatusPillSize.s28,
              ),
              isCompact: true,
              onTap: _noop,
            ),
            SizedBox(height: 10),
            CaseCard(
              eyebrow: 'Последнее изменённое',
              title: 'Исполнительный лист не принят',
              subtitle: 'Белов С. Р. · 4 документа ждут данных',
              status: StatusPill(
                label: 'Нужны данные',
                tone: AlgStatusTone.needsUser,
                size: StatusPillSize.s28,
              ),
              isCompact: true,
              onTap: _noop,
            ),
          ],
        ),
      ),
      const GallerySpecimen(
        label: 'CaseCard в шите «Требуют действия» — граница error и кнопка',
        child: CaseCard(
          title: 'Производство не возбуждено',
          subtitle: 'Петров К. И. · срок ответа вышел',
          status: StatusPill(label: 'Срок вышел', tone: AlgStatusTone.deadEnd),
          isCompact: true,
          isSubtitleError: true,
          hasErrorBorder: true,
          action: AppButton(
            label: 'Открыть жалобу',
            onTap: _noop,
            size: ButtonSize.md50,
          ),
          onTap: _noop,
        ),
      ),
      GallerySpecimen(
        label: 'CaseCardSkeleton — полная и компактная',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            CaseCardSkeleton(animate: animate),
            const SizedBox(height: 10),
            CaseCardSkeleton(isCompact: true, animate: animate),
          ],
        ),
      ),
      const GallerySpecimen(
        label: 'CaseSummaryCard — должник, статус, долг и производство',
        child: CaseSummaryCard(
          title: 'Иванов Павел Андреевич',
          subtitle: 'род. 14.03.1986 · Москва',
          status: WaitBadge(label: 'Ждём ответ'),
          metric: CaseSummaryValue(
            value: '320 000 ₽',
            caption: 'долг на 1 сентября',
          ),
          detail: CaseSummaryValue(
            value: 'ИП возбуждено',
            caption: '№ 12345/26/77001-ИП · Тверской ОСП',
          ),
        ),
      ),
      const GallerySpecimen(
        label: 'CaseSummaryCard черновик — долга нет, «—» приглушён',
        child: CaseSummaryCard(
          title: 'Петров Кирилл Иванович',
          status: StatusPill(
            label: 'Черновик',
            tone: AlgStatusTone.inProgress,
            size: StatusPillSize.s28,
          ),
          metric: CaseSummaryValue(
            value: '—',
            caption: 'долг не рассчитан',
            isMuted: true,
          ),
          detail: CaseSummaryValue(
            value: 'ИП не возбуждено',
            caption: 'Приказ от 04.02.2026',
          ),
        ),
      ),
      const GallerySpecimen(
        label: 'CallToPlan — «Плана пока нет» с прогрессом анкеты',
        child: CallToPlan(
          title: 'Плана пока нет',
          text: 'Опишите, что происходит, — через минуту будет план.',
          progress: 0.6,
          progressCaption: 'Анкета: 3 из 5 шагов',
        ),
      ),
      const GallerySpecimen(
        label: 'SummaryCard на S3 — текущий план со ссылкой',
        child: SummaryCard(
          text:
              'Пристав не совершает исполнительных действий. Подаём базовый '
              'комплекс ходатайств сразу, одним визитом.',
          metrics: <MetricItem>[
            MetricItem(value: '10', label: 'шагов'),
            MetricItem(value: '14', label: 'документов'),
            MetricItem(
              value: '12 окт',
              label: 'ближайший срок',
              isAccent: true,
            ),
          ],
          link: LinkRow(
            title: 'Открыть план',
            meta: 'версия 2 · 18 сентября',
            onTap: _noop,
          ),
        ),
      ),
      const GallerySpecimen(
        label: 'SummaryCard на S3 — план устарел: текст приглушён, без метрик',
        child: SummaryCard(
          text:
              'Пристав не совершает исполнительных действий. Подаём базовый '
              'комплекс ходатайств сразу, одним визитом.',
          isTextMuted: true,
          link: LinkRow(
            title: 'Открыть прежний план',
            meta: 'версия 2',
            muted: true,
            onTap: _noop,
          ),
        ),
      ),
      const GallerySpecimen(
        label: 'SummaryCard на S3 — документы: два счётчика',
        child: SummaryCard(
          metrics: <MetricItem>[
            MetricItem(value: '6', label: 'готовы'),
            MetricItem(value: '3', label: 'нужны данные', isAccent: true),
          ],
          link: LinkRow(title: 'Все документы', onTap: _noop),
        ),
      ),
      const GallerySpecimen(
        label: 'FactList — свёрнутые, раскрытая и незаполненная секции',
        child: FactList(
          children: <Widget>[
            FactRow(
              title: 'Стороны',
              summary: 'Вы — взыскатель · должник Иванов П. А.',
              onTap: _noop,
            ),
            FactExpanded(
              title: 'Производство и долг',
              entries: <(String, String)>[
                ('Номер ИП', '12345/26/77001-ИП от 04.03.2026'),
                ('Отдел', 'Тверской ОСП ГУФССП по Москве'),
                ('Долг', '320 000 ₽ на 01.09.2026'),
              ],
              onCollapse: _noop,
            ),
            FactRow.unfilled(
              title: 'Прошлые подачи',
              summary: 'Если ничего не подавали — так и отметьте',
              fillLabel: 'Заполнить',
              onTap: _noop,
            ),
          ],
        ),
      ),
    ],
  );
}
