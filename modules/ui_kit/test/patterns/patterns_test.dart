import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  group('RuleChips', () {
    const length = 'От 8 символов';
    const capital = 'Желательно — заглавная';

    AlgStatusTone toneOf(WidgetTester tester, String label) => tester
        .widget<StatusPill>(
          find.widgetWithText(StatusPill, label.toUpperCase()),
        )
        .tone;

    bool hasCheck(WidgetTester tester, String label) =>
        tester
            .widget<StatusPill>(
              find.widgetWithText(StatusPill, label.toUpperCase()),
            )
            .icon ==
        AlgIcons.check;

    testWidgets(
      'обязательное: нет — inProgress без галки, да — done с галкой',
      (tester) async {
        await pumpKit(
          tester,
          const RuleChips(
            rules: <RuleChipItem>[
              RuleChipItem(label: length, isMet: false),
              RuleChipItem(label: 'Есть цифра', isMet: true),
            ],
          ),
        );

        expect(toneOf(tester, length), AlgStatusTone.inProgress);
        expect(hasCheck(tester, length), isFalse);
        expect(toneOf(tester, 'Есть цифра'), AlgStatusTone.done);
        expect(hasCheck(tester, 'Есть цифра'), isTrue);
      },
    );

    testWidgets(
      'необязательное всегда нейтральное, выполнение — только галка',
      (tester) async {
        await pumpKit(
          tester,
          const RuleChips(
            rules: <RuleChipItem>[
              RuleChipItem(label: capital, isMet: true, isRequired: false),
            ],
          ),
        );

        expect(toneOf(tester, capital), AlgStatusTone.inProgress);
        expect(hasCheck(tester, capital), isTrue);
      },
    );

    testWidgets('красного нет ни в одном сочетании', (tester) async {
      await pumpKit(
        tester,
        const RuleChips(
          rules: <RuleChipItem>[
            RuleChipItem(label: length, isMet: false),
            RuleChipItem(label: 'Есть цифра', isMet: true),
            RuleChipItem(label: capital, isMet: false, isRequired: false),
          ],
        ),
      );

      final tones = tester
          .widgetList<StatusPill>(find.byType(StatusPill))
          .map((pill) => pill.tone);

      expect(tones, isNot(contains(AlgStatusTone.deadEnd)));
    });

    testWidgets('скринридер слышит состояние словами', (tester) async {
      final handle = tester.ensureSemantics();

      await pumpKit(
        tester,
        const RuleChips(
          rules: <RuleChipItem>[
            RuleChipItem(label: length, isMet: true),
            RuleChipItem(label: 'Есть цифра', isMet: false),
          ],
        ),
      );

      expect(find.bySemanticsLabel('От 8 символов, выполнено'), findsOneWidget);
      expect(find.bySemanticsLabel('Есть цифра, не выполнено'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('узкий экран и крупный шрифт — переносятся, без overflow', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const RuleChips(
          rules: <RuleChipItem>[
            RuleChipItem(label: length, isMet: true),
            RuleChipItem(label: 'Есть цифра', isMet: true),
            RuleChipItem(label: capital, isMet: false, isRequired: false),
          ],
        ),
        surfaceSize: const Size(360, 640),
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('DocRow', () {
    testWidgets('высота 40, иконка 18 accentText, название — row', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const DocRow(icon: AlgIcons.gavel, title: 'Исполнительный лист'),
      );

      final icon = tester.widget<Icon>(find.byIcon(AlgIcons.gavel));

      expect(tester.getSize(find.byType(DocRow)).height, 40);
      expect(icon.size, AlgShapes.iconXs);
      expect(icon.color, AlgColors.light.accentText);
      expect(
        tester.widget<Text>(find.text('Исполнительный лист')).style?.fontSize,
        AlgTypography.row.fontSize,
      );
    });

    testWidgets('длинное название переносится, строка растёт', (tester) async {
      await pumpKit(
        tester,
        const DocRow(
          icon: AlgIcons.receipt,
          title:
              'Номер производства, если оно возбуждено, и дата постановления '
              'о возбуждении',
        ),
        surfaceSize: const Size(360, 640),
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(DocRow)).height, greaterThan(40));
    });
  });

  group('RequirementsCard', () {
    testWidgets('капс-заголовок и строки на стекле', (tester) async {
      final handle = tester.ensureSemantics();

      await pumpKit(
        tester,
        const RequirementsCard(
          title: 'Понадобится под рукой',
          items: <RequirementItem>[
            RequirementItem(icon: AlgIcons.gavel, title: 'Исполнительный лист'),
            RequirementItem(icon: AlgIcons.person, title: 'ФИО должника'),
          ],
        ),
      );

      expect(find.text('ПОНАДОБИТСЯ ПОД РУКОЙ'), findsOneWidget);
      expect(find.byType(DocRow), findsNWidgets(2));
      expect(find.byType(GlassPanel), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Понадобится под рукой')),
        isSemantics(label: 'Понадобится под рукой', isHeader: true),
      );
      handle.dispose();
    });
  });
  group('PlanSkeleton', () {
    testWidgets('три шага на стекле, третий номер приглушён', (tester) async {
      await pumpKit(tester, const PlanSkeleton(animate: false));

      expect(find.byType(GlassPanel), findsOneWidget);
      final circles = tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .map((box) => box.decoration)
          .whereType<BoxDecoration>()
          .where((decoration) => decoration.shape == BoxShape.circle)
          .toList();
      expect(circles, hasLength(PlanSkeleton.stepCount));
      // Третий шаг ещё не подобран: его круг нейтральный, а не в primary.
      expect(circles.last.color, isNot(circles.first.color));
      expect(circles.first.color, circles[1].color);
    });

    testWidgets('скелет не озвучивается — пустые полосы', (tester) async {
      await pumpKit(tester, const PlanSkeleton(animate: false));

      expect(
        find.descendant(
          of: find.byType(PlanSkeleton),
          matching: find.byType(ExcludeSemantics),
        ),
        findsOneWidget,
      );
    });

    testWidgets('animate: false — дерево успокаивается', (tester) async {
      await pumpKit(tester, const PlanSkeleton(animate: false));

      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('animate: true — шиммер идёт', (tester) async {
      await pumpKit(tester, const PlanSkeleton(), settle: false);

      expect(tester.hasRunningAnimations, isTrue);
      // Полосы перерисовываются вместе с контроллером.
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.hasRunningAnimations, isTrue);
    });
  });

  group('QuestionCard', () {
    const options = <QuestionCardOption>[
      QuestionCardOption(label: 'Работает официально', isSelected: false),
      QuestionCardOption(label: 'Не работает', isSelected: true),
    ];

    Future<List<String>> pumpCard(
      WidgetTester tester, {
      QuestionCardKind kind = QuestionCardKind.single,
      bool isUnknown = false,
    }) async {
      final taps = <String>[];
      await pumpKit(
        tester,
        QuestionCard(
          number: 2,
          question: 'Чем занимается должник?',
          kind: kind,
          options: options,
          isUnknown: isUnknown,
          onOptionTap: (index) => taps.add('option $index'),
          onUnknownTap: () => taps.add('unknown'),
          onChooseTap: () => taps.add('choose'),
        ),
      );

      return taps;
    }

    testWidgets('один ответ: номер в заголовке, нажатие — индекс варианта', (
      tester,
    ) async {
      final taps = await pumpCard(tester);

      expect(find.text('2 · Чем занимается должник?'), findsOneWidget);
      expect(find.byType(SheetOptionRow), findsNWidgets(2));
      expect(find.text('Можно выбрать несколько'), findsNothing);

      await tester.tap(find.text('Работает официально'));
      await tester.tap(find.text('Не знаю'));

      expect(taps, ['option 0', 'unknown']);
    });

    testWidgets('несколько ответов: чекбоксы и подпись', (tester) async {
      final taps = await pumpCard(tester, kind: QuestionCardKind.multi);

      expect(find.byType(ChecklistRow), findsNWidgets(2));
      expect(find.text('Можно выбрать несколько'), findsOneWidget);

      await tester.tap(find.text('Не работает'));

      expect(taps, ['option 1']);
    });

    testWidgets('«Не знаю» — тач-зона не меньше 48', (tester) async {
      await pumpCard(tester);

      final size = tester.getSize(
        find
            .ancestor(
              of: find.text('Не знаю'),
              matching: find.byType(ConstrainedBox),
            )
            .first,
      );

      expect(size.width, greaterThanOrEqualTo(AlgShapes.minTouch));
      expect(size.height, greaterThanOrEqualTo(AlgShapes.minTouch));
    });

    testWidgets('отмечено «Не знаю»: варианты гаснут и нажимаются, «Выбрать»', (
      tester,
    ) async {
      final taps = await pumpCard(tester, isUnknown: true);

      final rows = tester.widgetList<SheetOptionRow>(
        find.byType(SheetOptionRow),
      );
      expect(rows.every((row) => row.isMuted), isTrue);

      await tester.tap(find.text('Выбрать'));
      await tester.tap(find.text('Работает официально'));

      expect(taps, ['choose', 'option 0']);
    });

    testWidgets('тип без поля: пояснение, вариантов нет, только «Не знаю»', (
      tester,
    ) async {
      final taps = await pumpCard(tester, kind: QuestionCardKind.unsupported);

      expect(find.byType(SheetOptionRow), findsNothing);
      expect(find.byType(ChecklistRow), findsNothing);
      expect(find.textContaining('пока не ввести'), findsOneWidget);

      await tester.tap(find.text('Не знаю'));
      expect(taps, ['unknown']);
    });

    testWidgets('тип без поля с «Не знаю» — снять нечем, «Выбрать» нет', (
      tester,
    ) async {
      await pumpCard(
        tester,
        kind: QuestionCardKind.unsupported,
        isUnknown: true,
      );

      expect(find.text('Не знаю'), findsOneWidget);
      expect(find.text('Выбрать'), findsNothing);
    });
  });
}
