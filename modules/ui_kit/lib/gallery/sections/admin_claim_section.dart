import 'package:flutter/material.dart';
import 'package:ui_kit/badges/alg_status_tone.dart';
import 'package:ui_kit/badges/status_pill.dart';
import 'package:ui_kit/badges/submit_badge.dart';
import 'package:ui_kit/cards/block_section.dart';
import 'package:ui_kit/cards/step_card.dart';
import 'package:ui_kit/feedback/alert_card.dart';
import 'package:ui_kit/gallery/gallery_section.dart';
import 'package:ui_kit/lists/doc_row.dart';
import 'package:ui_kit/lists/guide_file_row.dart';
import 'package:ui_kit/theme/alg_icons.dart';

/// Секция «Административный иск» (AG-0047, SPEC §4, §6, §9): строка
/// PDF-инструкции в четырёх состояниях, предупреждение блока первым
/// в разделе, срок подачи прошёл — пилюля и ходатайство вторым документом
/// с подписью. Своя секция — снимки части 1 не растут.
class AdminClaimSection extends StatelessWidget {
  const AdminClaimSection({super.key});

  static const String _pdfTitle = 'Скачать инструкцию по иску (PDF)';

  static const Widget _pretrial = AlertCard(
    icon: AlgIcons.warning,
    tone: AlertTone.neutral,
    title: 'Досудебный этап не пройден',
    text:
        'Перед подачей административного иска нужно пройти досудебное '
        'обжалование (ст. 122-124 ФЗ-229). Сейчас суд может вернуть иск.',
    primaryLabel: 'Сначала подать жалобы',
    onPrimary: _noop,
  );

  @override
  Widget build(BuildContext context) => const GallerySection(
    title: 'Административный иск (AG-0047)',
    children: <Widget>[
      GallerySpecimen(
        label: 'GuideFileRow — обычное: download',
        child: GuideFileRow(
          title: _pdfTitle,
          subtitle: 'PDF · 1,2 МБ · для вас, в суд не подаётся',
          state: GuideFileState.idle,
          onTap: _noop,
        ),
      ),
      GallerySpecimen(
        label: 'GuideFileRow — скачивается: индикатор, не нажимается',
        child: GuideFileRow(
          title: _pdfTitle,
          subtitle: 'Скачивается…',
          state: GuideFileState.downloading,
          onTap: _noop,
        ),
      ),
      GallerySpecimen(
        label: 'GuideFileRow — скачано: «Открыть»',
        child: GuideFileRow(
          title: 'Инструкция по иску (PDF)',
          subtitle: 'Скачано · 1,2 МБ',
          state: GuideFileState.downloaded,
          actionLabel: 'Открыть',
          onTap: _noop,
        ),
      ),
      GallerySpecimen(
        label: 'GuideFileRow — ошибка: рамка error, «Повторить»',
        child: GuideFileRow(
          title: _pdfTitle,
          subtitle: 'Не скачалось. Проверьте интернет',
          state: GuideFileState.failed,
          actionLabel: 'Повторить',
          onTap: _noop,
        ),
      ),
      GallerySpecimen(
        label:
            'BlockSection — предупреждение блока первым, шаг иска: '
            '«ПОДАТЬ ДО», документ, PDF',
        child: BlockSection(
          icon: AlgIcons.gavel,
          title: 'Административный иск',
          caption: '3 шага · подать до 20 ноября',
          isExpanded: true,
          onToggle: _noop,
          children: <Widget>[
            _pretrial,
            StepCard(
              number: 2,
              title: 'Подайте административный иск',
              caption: 'Иск подается в районный суд по месту нахождения ОСП.',
              badge: SubmitBadge(label: 'Подать до 20 ноября'),
              documents: <Widget>[
                DocRow(
                  icon: AlgIcons.description,
                  title: 'Административное исковое заявление',
                ),
              ],
              guide: GuideFileRow(
                title: _pdfTitle,
                subtitle: 'PDF · для вас, в суд не подаётся',
                state: GuideFileState.idle,
                onTap: _noop,
              ),
            ),
          ],
        ),
      ),
      GallerySpecimen(
        label:
            'StepCard — срок подачи прошёл: пилюля error, ходатайство '
            'с подписью',
        child: StepCard(
          number: 2,
          title: 'Подайте административный иск',
          caption: '2 документа · в районный суд',
          badge: StatusPill(
            label: 'Срок подачи прошёл',
            tone: AlgStatusTone.deadEnd,
          ),
          documents: <Widget>[
            DocRow(
              icon: AlgIcons.description,
              title: 'Административное исковое заявление',
            ),
            DocRow(
              icon: AlgIcons.description,
              title: 'Ходатайство о восстановлении срока',
              caption:
                  '10 рабочих дней с последнего отказа прошли. Укажите '
                  'уважительную причину и приложите доказательства',
            ),
          ],
        ),
      ),
    ],
  );
}

void _noop() {}
