import 'package:flutter/material.dart';
import 'package:ui_kit/badges/alg_status_tone.dart';
import 'package:ui_kit/badges/status_pill.dart';
import 'package:ui_kit/badges/wait_badge.dart';
import 'package:ui_kit/gallery/gallery_section.dart';
import 'package:ui_kit/theme/alg_icons.dart';

/// Секция «Статусы»: пять тонов SPEC §2.1 в пилюлях 24 и 28 и `WaitBadge`.
///
/// Подписи — демо: словарь статусов документа и дела решается в Q23,
/// кит знает только тоны.
class BadgesSection extends StatelessWidget {
  const BadgesSection({super.key});

  static const List<(AlgStatusTone, String)> _tones = <(AlgStatusTone, String)>[
    (AlgStatusTone.awaitingOtherSide, 'Ждём ответ'),
    (AlgStatusTone.needsUser, 'Нужны данные'),
    (AlgStatusTone.inProgress, 'В работе'),
    (AlgStatusTone.done, 'Готов'),
    (AlgStatusTone.deadEnd, 'Отписка'),
  ];

  @override
  Widget build(BuildContext context) => GallerySection(
    title: 'Статусы',
    children: <Widget>[
      for (final size in StatusPillSize.values)
        GallerySpecimen(
          label: 'StatusPill · ${size.name} — пять тонов AlgStatusTone',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final (AlgStatusTone tone, String label) in _tones)
                StatusPill(label: label, tone: tone, size: size),
            ],
          ),
        ),
      const GallerySpecimen(
        label: 'StatusPill · s28 + иконка 13',
        child: Row(
          children: <Widget>[
            StatusPill(
              label: 'Ждём ответ',
              tone: AlgStatusTone.awaitingOtherSide,
              size: StatusPillSize.s28,
              icon: AlgIcons.schedule,
            ),
          ],
        ),
      ),
      const GallerySpecimen(
        label: 'WaitBadge — единственное место жёлтого',
        child: Row(children: <Widget>[WaitBadge(label: 'Ответ до 12 октября')]),
      ),
    ],
  );
}
