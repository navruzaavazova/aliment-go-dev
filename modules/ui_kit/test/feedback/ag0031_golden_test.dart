import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

/// Снимок компонентов AG-0031 отдельно от снимков секций галереи: те
/// плывут от рендеринга и не перегенерируются в задачах фич.
void main() {
  testWidgets('шит действий, диалоги-вопросы, «Завершённые» — light', (
    tester,
  ) async {
    await pumpKit(
      tester,
      SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            ActionMenuSheet<int>(
              title: 'Пристав бездействует',
              message: 'Иванов П. А.',
              items: const <ActionMenuItem<int>>[
                ActionMenuItem<int>(
                  value: 0,
                  icon: AlgIcons.edit,
                  label: 'Переименовать',
                ),
                ActionMenuItem<int>(
                  value: 1,
                  icon: AlgIcons.taskAlt,
                  label: 'Завершить дело',
                  isEnabled: false,
                  hint: 'Дождитесь, пока соберём план',
                ),
                ActionMenuItem<int>(
                  value: 2,
                  icon: AlgIcons.delete,
                  label: 'Удалить дело',
                  isDestructive: true,
                ),
              ],
              onSelected: (_) {},
              onClose: () {},
              closeSemanticsLabel: 'Закрыть',
            ),
            const SizedBox(height: 24),
            ConfirmDialog(
              title: 'Удалить дело?',
              message:
                  '«Пристав бездействует» удалится вместе со всем, что '
                  'в нём есть. Сроки перестанем считать, напоминаний не будет.',
              details: const ConfirmDetailsList(
                rows: <(IconData, String)>[
                  (AlgIcons.description, 'План, версия 2'),
                  (AlgIcons.folder, '14 документов'),
                  (AlgIcons.schedule, '5 подач и их сроки'),
                  (AlgIcons.history, 'История и факты дела'),
                ],
              ),
              footnote: 'Скачанные .docx на телефоне останутся.',
              actionLabel: 'Удалить',
              actionVariant: ButtonVariant.destructive,
              onAction: () {},
              secondaryLabel: 'Отмена',
              onSecondary: () {},
              secondaryStyle: ConfirmSecondaryStyle.cancel,
            ),
            const SizedBox(height: 24),
            ConfirmDialog(
              title: 'Завершить дело?',
              message:
                  'Отметьте, если взыскание закончилось: долг погашен, '
                  'ребёнок вырос или вы договорились. Дело уйдёт '
                  'в «Завершённые».',
              secondaryMessage:
                  'План, документы и история сохранятся. Сроки и напоминания '
                  'остановим. Вернуть в работу можно в любой момент.',
              actionLabel: 'Завершить',
              actionVariant: ButtonVariant.primary,
              onAction: () {},
              secondaryLabel: 'Отмена',
              onSecondary: () {},
              secondaryStyle: ConfirmSecondaryStyle.cancel,
            ),
            const SizedBox(height: 24),
            CollapsibleSectionHeader(
              title: 'Завершённые',
              count: 2,
              isExpanded: true,
              onTap: () {},
            ),
            CaseCard(
              title: 'Задолженность взыскана',
              subtitle: 'Кузнецов Р. М. · завершено 12 августа',
              status: const StatusPill(
                label: 'Завершено',
                tone: AlgStatusTone.inProgress,
                size: StatusPillSize.s28,
              ),
              isCompact: true,
              isMuted: true,
              onTap: () {},
            ),
          ],
        ),
      ),
      surfaceSize: const Size(390, 1500),
      settle: false,
    );

    await expectLater(
      find.byType(SingleChildScrollView).first,
      matchesGoldenFile('goldens/ag0031_light.png'),
    );
  });
}
