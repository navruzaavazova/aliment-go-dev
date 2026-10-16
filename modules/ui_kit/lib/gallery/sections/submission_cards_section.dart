import 'package:flutter/material.dart';
import 'package:ui_kit/badges/alg_status_tone.dart';
import 'package:ui_kit/badges/status_pill.dart';
import 'package:ui_kit/badges/wait_badge.dart';
import 'package:ui_kit/buttons/app_button.dart';
import 'package:ui_kit/buttons/text_link.dart';
import 'package:ui_kit/cards/section_link_card.dart';
import 'package:ui_kit/cards/submission_card.dart';
import 'package:ui_kit/cards/submission_card_skeleton.dart';
import 'package:ui_kit/gallery/gallery_section.dart';

/// Секция «Карточка подачи» — `SubmissionCard` во всех состояниях кадра
/// `#card` (SPEC AG-0023 §3) и вход в раздел `SectionLinkCard` (§1): своя, а не в «Доменных паттернах», чтобы
/// снимок паттернов не рос с каждой фичей.
class SubmissionCardsSection extends StatelessWidget {
  const SubmissionCardsSection({this.animate = true, super.key});

  /// Шиммер скелета; в снимках выключен.
  final bool animate;

  static void _noop() {}

  static const String _uk157 = 'Заявление о возбуждении уголовного дела';

  @override
  Widget build(BuildContext context) => GallerySection(
    title: 'Карточка подачи',
    children: <Widget>[
      const GallerySpecimen(
        label: 'waiting — ЖДЁМ, рабочие дни',
        child: SubmissionCard(
          title: 'Заявление о ходе производства',
          subtitle: 'Подано лично 18.09.2026',
          status: WaitBadge(label: 'Ждём'),
          progress: 15 / 16,
          metaStart: '15 из 16 рабочих дней',
          metaEnd: 'ответ до 12 октября',
          onTap: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'check — ПРОВЕРКА 157 УК, сутки выделены',
        child: SubmissionCard(
          title: _uk157,
          subtitle: 'Подано лично 03.10.2026',
          status: WaitBadge(label: 'Проверка'),
          progress: 0.6,
          metaStart: '6 из 10 суток',
          metaEnd: 'решение до 13 октября',
          isMetaStartStrong: true,
          note: 'Обычно 3 суток. Могут продлить до 10, прокурор — до 30.',
          onTap: _noop,
        ),
      ),
      GallerySpecimen(
        label: 'overdue — СРОК ВЫШЕЛ, граница error, кнопка и ссылка',
        child: SubmissionCard(
          title: 'Заявление о ходе производства',
          subtitle: 'Подано лично 08.09.2026',
          status: const StatusPill(
            label: 'Срок вышел',
            tone: AlgStatusTone.deadEnd,
            size: StatusPillSize.s28,
          ),
          progress: 1,
          metaStart: '16 из 16 рабочих дней',
          metaEnd: 'ответ был нужен до 30 сентября',
          isMetaEndError: true,
          hasErrorBorder: true,
          exit: const SubmissionCardExit(
            text: 'Ответа нет в срок — основание для жалобы начальнику ОСП.',
          ),
          primaryAction: const AppButton(
            label: 'Открыть жалобу',
            onTap: _noop,
            size: ButtonSize.md50,
          ),
          link: const TextLink(label: 'Ответ пришёл — отметить', onTap: _noop),
          onTap: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'in_transit — В ПУТИ, ссылка слева',
        child: SubmissionCard(
          title: 'Ходатайство об ограничении выезда',
          subtitle: 'Почтой · отправлено 05.10.2026',
          status: StatusPill(
            label: 'В пути',
            tone: AlgStatusTone.inProgress,
            size: StatusPillSize.s28,
          ),
          note: 'Вручения ещё не было — срок не идёт.',
          link: TextLink(label: 'Добавить дату вручения', onTap: _noop),
          onTap: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'appeal — ОТКАЗ, идёт срок жалобы, выход в плане',
        child: SubmissionCard(
          title: 'Заявление о розыске',
          subtitle: 'Почтой 01.09.2026 · отказ 02.10.2026',
          status: StatusPill(
            label: 'Отказ',
            tone: AlgStatusTone.deadEnd,
            size: StatusPillSize.s28,
          ),
          progress: 0.5,
          metaStart: '5 из 10 рабочих дней',
          metaEnd: 'жалобу — до 16 октября',
          exit: SubmissionCardExit(
            text:
                'Жалоба на отказ — в течение 10 рабочих дней. Документ '
                'добавлен в план.',
            actionLabel: 'Открыть',
            onAction: _noop,
          ),
          onTap: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'closed — срок жалобы истёк',
        child: SubmissionCard(
          title: 'Заявление по ст. 5.35.1 КоАП',
          subtitle: 'Подано лично 01.09.2026 · отказ 25.09.2026',
          status: StatusPill(
            label: 'Отказ',
            tone: AlgStatusTone.deadEnd,
            size: StatusPillSize.s28,
          ),
          note: 'Срок жалобы истёк 9 октября',
          exit: SubmissionCardExit(
            text:
                'Отказ без обоснования — жалоба по линии ФССП. Документ '
                'добавлен в план.',
            actionLabel: 'Открыть',
            onAction: _noop,
          ),
          onTap: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'closed — отписка, выход не в плане',
        child: SubmissionCard(
          title: 'Расчёт задолженности',
          subtitle: 'Подано лично 01.06.2024 · ответ 20.06.2024',
          status: StatusPill(
            label: 'Отписка',
            tone: AlgStatusTone.deadEnd,
            size: StatusPillSize.s28,
          ),
          exit: SubmissionCardExit(
            text: 'Отписка — основание для жалобы начальнику ОСП.',
            actionLabel: 'Открыть',
            onAction: _noop,
          ),
          onTap: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'closed — справка, выход в плане (D67)',
        child: SubmissionCard(
          title: 'Заявление о ходе производства',
          subtitle: 'Подано лично 01.07.2026 · справка 15.07.2026',
          status: StatusPill(
            label: 'Справка',
            tone: AlgStatusTone.deadEnd,
            size: StatusPillSize.s28,
          ),
          exit: SubmissionCardExit(
            text:
                'Справка — основание для жалобы начальнику ОСП. '
                'Документ добавлен в план.',
            actionLabel: 'Открыть',
            onAction: _noop,
          ),
          onTap: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'closed — уведомление, выход не в плане (D67)',
        child: SubmissionCard(
          title: 'Ходатайство о розыске',
          subtitle: 'Почтой 01.08.2026 · уведомление 20.08.2026',
          status: StatusPill(
            label: 'Уведомление',
            tone: AlgStatusTone.deadEnd,
            size: StatusPillSize.s28,
          ),
          exit: SubmissionCardExit(
            text: 'Уведомление — основание для жалобы начальнику ОСП.',
            actionLabel: 'Открыть',
            onAction: _noop,
          ),
          onTap: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'fulfilled — ВЫПОЛНЕНО',
        child: SubmissionCard(
          title: 'Ограничение выезда',
          subtitle: 'Подано лично 05.09.2024 · ответ 19.09.2024',
          status: StatusPill(
            label: 'Выполнено',
            tone: AlgStatusTone.done,
            size: StatusPillSize.s28,
          ),
          onTap: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'sent — НАПРАВЛЕНО, только во «Все»',
        child: SubmissionCard(
          title: 'Жалоба в прокуратуру',
          subtitle: 'Почтой 25.09.2026',
          status: StatusPill(
            label: 'Направлено',
            tone: AlgStatusTone.inProgress,
            size: StatusPillSize.s28,
          ),
          note: 'Сроки не отслеживаем — просто направляем.',
          onTap: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'unknown — без статуса, нажатие открывает правку',
        child: SubmissionCard(
          title: 'Заявление об объявлении розыска',
          subtitle: 'Подано лично 05.09.2026',
          onTap: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'SectionLinkCard — вход «Мои подачи» на S8: ждут ответа',
        child: SectionLinkCard(
          title: 'Мои подачи',
          subtitle: '2 ждут ответа · ближайший 12 октября',
          onTap: _noop,
        ),
      ),
      const GallerySpecimen(
        label: 'SectionLinkCard — срок вышел',
        child: SectionLinkCard(
          title: 'Мои подачи',
          subtitle: 'Срок ответа вышел · 1 подача',
          isError: true,
          onTap: _noop,
        ),
      ),
      GallerySpecimen(
        label: 'Скелет — загрузка',
        child: SubmissionCardSkeleton(animate: animate),
      ),
    ],
  );
}
