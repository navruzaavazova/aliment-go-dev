import 'package:flutter/material.dart';
import 'package:ui_kit/badges/alg_status_tone.dart';
import 'package:ui_kit/badges/status_pill.dart';
import 'package:ui_kit/gallery/gallery_section.dart';
import 'package:ui_kit/lists/clarification_list.dart';
import 'package:ui_kit/lists/history_event_row.dart';
import 'package:ui_kit/lists/section_caps.dart';
import 'package:ui_kit/theme/alg_icons.dart';

/// Секция «История» — лента S10 (SPEC AG-0033 §2, D72): события по видам,
/// раскрытый ход с уточнениями, длинные подписи. Своя, чтобы снимки
/// соседних секций не менялись.
class HistorySection extends StatelessWidget {
  const HistorySection({super.key});

  static void _noop() {}

  @override
  Widget build(BuildContext context) => const GallerySection(
    title: 'История',
    children: <Widget>[
      GallerySpecimen(
        label: 'HistoryEventGroup — день ленты: все виды событий',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SectionCaps(title: '18 сентября'),
            SizedBox(height: 8),
            HistoryEventGroup(
              rows: <Widget>[
                HistoryEventRow.icon(
                  icon: AlgIcons.markEmailUnread,
                  tone: HistoryEventTone.error,
                  title: 'Ответ пристава: отказ',
                  subtitle: 'Заявление о розыске · жалобу — до 16 октября',
                  trailing: HistoryEventChevron(),
                  onTap: _noop,
                ),
                HistoryEventRow.dot(
                  title: 'План · версия 2',
                  subtitle: '10 шагов · 14 документов',
                  isPrimary: true,
                  trailing: HistoryEventStatus(
                    StatusPill(label: 'Текущая', tone: AlgStatusTone.needsUser),
                  ),
                  onTap: _noop,
                ),
                HistoryEventRow.icon(
                  icon: AlgIcons.chatBubble,
                  tone: HistoryEventTone.accent,
                  title: 'Удержания прекратились, долг вырос',
                  subtitle: '3 уточнения',
                  trailing: HistoryEventToggle(isExpanded: false),
                  onTap: _noop,
                ),
                HistoryEventRow.icon(
                  icon: AlgIcons.eventAvailable,
                  tone: HistoryEventTone.success,
                  title: 'Подано 5 документов',
                  subtitle: 'Лично',
                  trailing: HistoryEventChevron(),
                  onTap: _noop,
                ),
                HistoryEventRow.dot(
                  title: 'План · версия 1',
                  subtitle: '7 шагов · 9 документов',
                  isPrimary: true,
                  trailing: HistoryEventChevron(),
                  onTap: _noop,
                ),
                HistoryEventRow.dot(
                  title: 'Дело создано',
                  subtitle: '14 сентября, 19:05',
                ),
              ],
            ),
          ],
        ),
      ),
      GallerySpecimen(
        label: 'HistoryEventRow — ход раскрыт, ClarificationList',
        child: HistoryEventGroup(
          rows: <Widget>[
            HistoryEventRow.icon(
              icon: AlgIcons.chatBubble,
              tone: HistoryEventTone.accent,
              title: 'Удержания прекратились, долг вырос',
              subtitle: '18 сентября, 14:20 · ход 2',
              trailing: HistoryEventToggle(isExpanded: true),
              details: ClarificationList(
                title: 'Уточнения · 3',
                entries: <ClarificationEntry>[
                  ClarificationEntry(
                    question: 'Чем занимается должник?',
                    answer: 'Не знаю',
                  ),
                  ClarificationEntry(
                    question: 'Ездит ли должник на автомобиле?',
                    answer: 'Да',
                  ),
                  ClarificationEntry(
                    question: 'Что мешает взысканию?',
                    answer: 'Пристав не отвечает на обращения',
                  ),
                ],
                note: '«Не знаю» стало допущением в версии 2.',
              ),
              onTap: _noop,
            ),
          ],
        ),
      ),
      GallerySpecimen(
        label: 'HistoryEventRow — ход без сути, ответ без срока, длинный текст',
        child: HistoryEventGroup(
          rows: <Widget>[
            HistoryEventRow.icon(
              icon: AlgIcons.chatBubble,
              tone: HistoryEventTone.accent,
              title: 'Ситуация изменилась',
              subtitle: 'Таймаут',
              trailing: HistoryEventToggle(isExpanded: false),
              onTap: _noop,
            ),
            HistoryEventRow.icon(
              icon: AlgIcons.markEmailUnread,
              tone: HistoryEventTone.muted,
              title: 'Ответ пристава: выполнено',
              subtitle:
                  'Заявление о возбуждении уголовного дела по статье 157 УК РФ '
                  'в отношении должника по алиментам',
              trailing: HistoryEventChevron(),
              onTap: _noop,
            ),
          ],
        ),
      ),
    ],
  );
}
