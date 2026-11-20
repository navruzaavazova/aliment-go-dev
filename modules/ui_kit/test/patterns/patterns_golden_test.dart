import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/gallery/sections/patterns_section.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  group('Доменные паттерны', () {
    for (final (String name, Brightness brightness) in <(String, Brightness)>[
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets('все нарисованные состояния — $name', (tester) async {
        await pumpKit(
          tester,
          const PatternsSection(),
          brightness: brightness,
          surfaceSize: const Size(390, 4300),
          // В секции живёт шиммер PlanSkeleton — снимок после одного кадра.
          settle: false,
        );

        await expectLater(
          find.byType(PatternsSection),
          matchesGoldenFile('goldens/patterns_$name.png'),
        );
      });
    }

    testWidgets('крупный системный шрифт — textScale 1.3', (tester) async {
      await pumpKit(
        tester,
        const PatternsSection(),
        textScale: 1.3,
        surfaceSize: const Size(390, 5600),
        settle: false,
      );

      await expectLater(
        find.byType(PatternsSection),
        matchesGoldenFile('goldens/patterns_large_text.png'),
      );
    });
  });

  group('PlanSkeleton', () {
    testWidgets('скелет плана — светлая тема (D48)', (tester) async {
      await pumpKit(
        tester,
        const PlanSkeleton(animate: false),
        surfaceSize: const Size(390, 240),
      );

      await expectLater(
        find.byType(PlanSkeleton),
        matchesGoldenFile('goldens/plan_skeleton.png'),
      );
    });
  });

  group('План S8', () {
    testWidgets('StepCard — светлая тема (D48)', (tester) async {
      await pumpKit(
        tester,
        Column(
          key: const Key('plan-step-cards'),
          children: <Widget>[
            StepCard(
              number: 1,
              title: 'Подайте базовые ходатайства — все сразу',
              caption: '5 документов · одним визитом · штамп на каждом',
              documents: <Widget>[
                DocRow.ready(
                  title: 'Заявление о ходе производства',
                  onTap: () {},
                  onDownload: () {},
                ),
                DocRow.missing(
                  title: 'Арест счетов и имущества',
                  statusLabel: 'Нужны данные',
                  onTap: () {},
                ),
                // Подан (AG-0022): пилюля вместо скачивания.
                DocRow.submitted(
                  title: 'Выявление имущества и доходов',
                  statusLabel: 'Подано',
                  onTap: () {},
                ),
                const DocRow(
                  icon: AlgIcons.description,
                  title: 'Жалоба начальнику ОСП',
                ),
              ],
            ),
            const SizedBox(height: 12),
            const StepCard(
              number: 2,
              title: 'Дождитесь ответа пристава',
              caption: '16 раб. дней с вручения',
              badge: WaitBadge(label: 'Ответ до 12 октября'),
            ),
            const SizedBox(height: 12),
            const StepCard(number: 3, title: 'Потом', isMuted: true),
            const SizedBox(height: 12),
            // Шаг-ветка (AG-0034, D73): плашка условия и «Пришёл ответ».
            StepCard(
              number: 4,
              title: 'Обжалуйте отписку',
              caption: 'Жалоба начальнику ОСП',
              condition: 'Если пришла отписка или срок ответа истёк',
              documents: <Widget>[
                DocRow.ready(
                  title: 'Жалоба начальнику ОСП',
                  onTap: () {},
                  onDownload: () {},
                ),
              ],
              actionLabel: 'Пришёл ответ',
              onAction: () {},
            ),
          ],
        ),
        surfaceSize: const Size(390, 820),
      );

      await expectLater(
        find.byKey(const Key('plan-step-cards')),
        matchesGoldenFile('goldens/plan_step_cards.png'),
      );
    });
  });

  group('План S8 — смена статуса (AG-0048, D84)', () {
    testWidgets('StepCard: действие с иконкой swap_horiz — светлая тема', (
      tester,
    ) async {
      await pumpKit(
        tester,
        StepCard(
          key: const Key('step-switch-status'),
          number: 3,
          title: 'Подайте заявление о возбуждении производства по дубликату',
          caption:
              'Дальше — как при статусе «Не возбуждено»: дубликат и '
              'заявление — в ОСП',
          actionLabel: 'Изменить статус на «Не возбуждено»',
          actionIcon: AlgIcons.swapHoriz,
          onAction: () {},
        ),
        surfaceSize: const Size(390, 240),
      );

      await expectLater(
        find.byKey(const Key('step-switch-status')),
        matchesGoldenFile('goldens/step_card_switch_status.png'),
      );
    });
  });

  group('План S8 — карточки', () {
    testWidgets('SummaryCard, WarningCard, ExplanationCard — светлая тема', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const Column(
          key: Key('plan-cards'),
          children: <Widget>[
            SummaryCard(
              text: 'Пристав не совершает исполнительных действий.',
              metrics: <MetricItem>[
                MetricItem(value: '3', label: 'шага'),
                MetricItem(value: '—', label: 'документов', isMuted: true),
                MetricItem(
                  value: '12 окт.',
                  label: 'срок ответа',
                  isAccent: true,
                ),
              ],
            ),
            SizedBox(height: 12),
            WarningCard(
              items: <String>[
                'Заявление по ст. 5.35.1 КоАП обязательно.',
                'Перед подачей иска проконсультируйтесь с юристом.',
              ],
            ),
            SizedBox(height: 12),
            ExplanationCard(
              title: 'Почему останавливаемся',
              text: 'Для взыскания за рубежом нужны другие правила.',
            ),
          ],
        ),
        surfaceSize: const Size(390, 560),
      );

      await expectLater(
        find.byKey(const Key('plan-cards')),
        matchesGoldenFile('goldens/plan_cards.png'),
      );
    });
  });
}
