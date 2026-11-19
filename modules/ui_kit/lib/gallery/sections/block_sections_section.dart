import 'package:flutter/material.dart';
import 'package:ui_kit/badges/submit_badge.dart';
import 'package:ui_kit/badges/wait_badge.dart';
import 'package:ui_kit/cards/block_section.dart';
import 'package:ui_kit/cards/step_card.dart';
import 'package:ui_kit/feedback/info_banner.dart';
import 'package:ui_kit/gallery/gallery_section.dart';
import 'package:ui_kit/lists/doc_row.dart';
import 'package:ui_kit/theme/alg_icons.dart';

/// Секция «Раздел блока» (AG-0044, SPEC §2, `#kit`): `BlockSection`
/// раскрыт, свёрнут, срок прошёл, все шаги выполнены, длинное название,
/// архив. Своя секция — чтобы снимок спецблоков не рос.
class BlockSectionsSection extends StatelessWidget {
  const BlockSectionsSection({super.key});

  static const Widget _ospHint = InfoBanner(
    icon: AlgIcons.localPostOffice,
    text:
        'Ходатайства отправляйте почтой 1 классом с описью вложения или '
        'отдавайте в канцелярию ОСП под штамп.',
  );

  static const Widget _submitStep = StepCard(
    number: 1,
    title: 'Подайте заявление об объявлении розыска',
    caption: 'Лично или почтой',
    badge: SubmitBadge(label: 'Подать до 20 ноября'),
    documents: <Widget>[
      DocRow(
        icon: AlgIcons.description,
        title: 'Заявление об объявлении розыска',
      ),
    ],
  );

  static const Widget _waitStep = StepCard(
    number: 2,
    title: 'Дождитесь постановления о розыске',
    caption: 'Пристав рассматривает заявление',
    badge: WaitBadge(label: 'Ответ до 10 декабря'),
  );

  @override
  Widget build(BuildContext context) => const GallerySection(
    title: 'Раздел блока (AG-0044)',
    children: <Widget>[
      GallerySpecimen(
        label: 'BlockSection — раскрыт: подсказка и шаги 1…N',
        child: BlockSection(
          icon: AlgIcons.personSearch,
          title: 'Розыск должника',
          caption: '2 шага · подать до 20 ноября',
          isExpanded: true,
          onToggle: _noop,
          children: <Widget>[_ospHint, _submitStep, _waitStep],
        ),
      ),
      GallerySpecimen(
        label: 'BlockSection — свёрнут: только ожидание',
        child: BlockSection(
          icon: AlgIcons.lock,
          title: 'Арест и реализация',
          caption: '1 шаг · ответ до 4 декабря',
          isExpanded: false,
          onToggle: _noop,
          children: <Widget>[_waitStep],
        ),
      ),
      GallerySpecimen(
        label: 'BlockSection — срок прошёл: подпись и граница error',
        child: BlockSection(
          icon: AlgIcons.report,
          title: '5.35.1 КоАП',
          caption: 'Срок подачи прошёл 17 ноября',
          tone: BlockSectionTone.error,
          isExpanded: true,
          onToggle: _noop,
          children: <Widget>[_submitStep],
        ),
      ),
      GallerySpecimen(
        label: 'BlockSection — все шаги выполнены: check на тинте success',
        child: BlockSection(
          icon: AlgIcons.calculate,
          title: 'Расчёт задолженности',
          caption: 'Все шаги выполнены',
          tone: BlockSectionTone.success,
          isExpanded: false,
          onToggle: _noop,
        ),
      ),
      GallerySpecimen(
        label: 'BlockSection — длинное название и подпись: перенос',
        child: BlockSection(
          icon: AlgIcons.factCheck,
          title: 'Контроль исполнения административного наказания должника',
          caption: '3 шага · подать до 20 ноября',
          isExpanded: false,
          onToggle: _noop,
        ),
      ),
      GallerySpecimen(
        label: 'BlockSection — архив: раскрыт, подпись без срока',
        child: BlockSection(
          icon: AlgIcons.landscape,
          title: 'Земельный участок',
          caption: '1 шаг',
          isExpanded: true,
          onToggle: _noop,
          children: <Widget>[
            StepCard(
              number: 1,
              title: 'Подайте иск о выделе земельного участка',
              documents: <Widget>[
                DocRow(icon: AlgIcons.description, title: 'Исковое заявление'),
              ],
            ),
          ],
        ),
      ),
    ],
  );
}

void _noop() {}
