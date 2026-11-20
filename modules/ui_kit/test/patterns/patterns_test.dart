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

    testWidgets(
      'ready: залитая check_circle success, тап по строке и download',
      (tester) async {
        var opened = 0;
        var downloaded = 0;
        await pumpKit(
          tester,
          DocRow.ready(
            title: 'Заявление о ходе производства',
            onTap: () => opened++,
            onDownload: () => downloaded++,
          ),
        );

        final icon = tester.widget<Icon>(find.byIcon(AlgIcons.checkCircle));
        expect(icon.color, AlgColors.light.success);
        expect(icon.fill, 1);
        expect(find.byType(StatusPill), findsNothing);

        await tester.tap(find.text('Заявление о ходе производства'));
        await tester.tap(find.byIcon(AlgIcons.download));

        expect(opened, 1);
        expect(downloaded, 1);
        expect(
          find.bySemanticsLabel('Скачать «Заявление о ходе производства»'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'ready скачивается: спиннер вместо download той же ширины (AG-0017)',
      (tester) async {
        var downloaded = 0;
        await pumpKit(
          tester,
          DocRow.ready(
            title: 'Заявление о ходе производства',
            onDownload: () => downloaded++,
            isDownloading: true,
          ),
          settle: false,
        );

        expect(find.byIcon(AlgIcons.download), findsNothing);
        expect(find.byType(Spinner), findsOneWidget);
        expect(
          tester.getSize(
            find
                .ancestor(
                  of: find.byType(Spinner),
                  matching: find.byType(SizedBox),
                )
                .first,
          ),
          const Size.square(AlgShapes.minTouch),
        );
        expect(
          find.bySemanticsLabel('Скачивается «Заявление о ходе производства»'),
          findsOneWidget,
        );

        await tester.tap(find.byType(Spinner));
        expect(downloaded, 0);
      },
    );

    testWidgets('ready без onDownload — download неактивна', (tester) async {
      await pumpKit(
        tester,
        const DocRow.ready(title: 'Заявление', onDownload: null),
      );

      final action = tester.widget<IconAction>(find.byType(IconAction));
      expect(action.onTap, isNull);
      final icon = tester.widget<Icon>(find.byIcon(AlgIcons.download));
      expect(icon.color, AlgColors.light.onSurfaceDisabled);
    });

    testWidgets(
      'missing: edit_note accentText и пилюля needsUser, без download',
      (tester) async {
        var opened = 0;
        await pumpKit(
          tester,
          DocRow.missing(
            title: 'Арест счетов и имущества',
            statusLabel: 'Нужны данные',
            onTap: () => opened++,
          ),
        );

        final icon = tester.widget<Icon>(find.byIcon(AlgIcons.editNote));
        final pill = tester.widget<StatusPill>(find.byType(StatusPill));

        expect(icon.color, AlgColors.light.accentText);
        expect(pill.tone, AlgStatusTone.needsUser);
        expect(find.text('НУЖНЫ ДАННЫЕ'), findsOneWidget);
        expect(find.byIcon(AlgIcons.download), findsNothing);

        await tester.tap(find.byType(DocRow));
        expect(opened, 1);
      },
    );

    testWidgets('submitted: check_circle success и пилюля done, без download', (
      tester,
    ) async {
      var opened = 0;
      await pumpKit(
        tester,
        DocRow.submitted(
          title: 'Заявление о ходе производства',
          statusLabel: 'Подано',
          onTap: () => opened++,
        ),
      );

      final pill = tester.widget<StatusPill>(find.byType(StatusPill));
      final icons = tester.widgetList<Icon>(find.byIcon(AlgIcons.checkCircle));

      expect(icons.first.color, AlgColors.light.success);
      expect(pill.tone, AlgStatusTone.done);
      expect(pill.icon, AlgIcons.checkCircle);
      expect(find.text('ПОДАНО'), findsOneWidget);
      expect(find.byIcon(AlgIcons.download), findsNothing);
      expect(
        tester.getSize(find.byType(DocRow)).height,
        greaterThanOrEqualTo(AlgShapes.minTouch),
      );

      await tester.tap(find.byType(DocRow));
      expect(opened, 1);
    });

    testWidgets('caption — подпись под названием', (tester) async {
      await pumpKit(
        tester,
        const DocRow(
          icon: AlgIcons.description,
          title: 'Заявление',
          caption: 'Из плана · шаг 2',
        ),
      );

      expect(find.text('Заявление'), findsOneWidget);
      expect(find.text('Из плана · шаг 2'), findsOneWidget);
    });

    testWidgets('нажимается — тач-зона не меньше 48; без onTap — 40', (
      tester,
    ) async {
      await pumpKit(
        tester,
        Column(
          children: <Widget>[
            DocRow(
              icon: AlgIcons.description,
              title: 'Жалоба начальнику ОСП',
              onTap: () {},
            ),
            const DocRow(icon: AlgIcons.description, title: 'Без перехода'),
          ],
        ),
      );

      final rows = find.byType(DocRow);
      expect(
        tester.getSize(rows.first).height,
        greaterThanOrEqualTo(AlgShapes.minTouch),
      );
      expect(tester.getSize(rows.last).height, 40);
    });
  });

  group('StepCard', () {
    testWidgets('номер, заголовок rowStrong, подпись caption', (tester) async {
      await pumpKit(
        tester,
        const StepCard(
          number: 2,
          title: 'Проверьте должника',
          caption: 'Раз в неделю',
        ),
      );

      expect(find.text('2'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('Проверьте должника')).style?.fontWeight,
        AlgTypography.rowStrong.fontWeight,
      );
      expect(
        tester.widget<Text>(find.text('Раз в неделю')).style?.color,
        AlgColors.light.onSurfaceMuted,
      );
    });

    testWidgets('бейдж и строки документов под карточкой шага', (tester) async {
      await pumpKit(
        tester,
        const StepCard(
          number: 1,
          title: 'Подайте ходатайства',
          badge: WaitBadge(label: 'Ответ до 12 октября'),
          documents: <Widget>[
            DocRow(icon: AlgIcons.description, title: 'Первый'),
            DocRow(icon: AlgIcons.description, title: 'Второй'),
          ],
        ),
      );

      expect(find.text('ОТВЕТ ДО 12 ОКТЯБРЯ'), findsOneWidget);
      expect(find.byType(DocRow), findsNWidgets(2));
      expect(
        tester.getTopLeft(find.text('Первый')).dy,
        lessThan(tester.getTopLeft(find.text('Второй')).dy),
      );
    });

    testWidgets('номер «потом» — на нейтральной заливке', (tester) async {
      await pumpKit(
        tester,
        const StepCard(number: 4, title: 'Потом', isMuted: true),
      );

      expect(
        tester.widget<Text>(find.text('4')).style?.color,
        AlgColors.light.onSurfaceVariant,
      );
    });

    testWidgets('узкий экран и крупный шрифт — без overflow', (tester) async {
      await pumpKit(
        tester,
        StepCard(
          number: 10,
          title: 'Подайте базовые ходатайства — все сразу, ' * 2,
          caption: '5 документов · одним визитом · штамп на каждом ' * 2,
          documents: <Widget>[
            DocRow.missing(
              title: 'Ходатайство об аресте счетов и имущества должника ' * 2,
              statusLabel: 'Нужны данные',
            ),
          ],
        ),
        surfaceSize: const Size(360, 640),
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('StepCard — шаг-ветка (AG-0034, D73)', () {
    testWidgets('плашка условия и действие внизу', (tester) async {
      var taps = 0;
      await pumpKit(
        tester,
        StepCard(
          number: 3,
          title: 'Обжалуйте отписку',
          condition: 'Если пришла отписка',
          actionLabel: 'Пришёл ответ',
          onAction: () => taps++,
        ),
      );

      expect(find.text('Если пришла отписка'), findsOneWidget);
      await tester.tap(find.text('Пришёл ответ'));
      expect(taps, 1);
    });

    testWidgets('иконка действия — у ссылки (AG-0048, D84)', (tester) async {
      var taps = 0;
      await pumpKit(
        tester,
        StepCard(
          number: 3,
          title: 'Подайте заявление по дубликату',
          actionLabel: 'Изменить статус на «Не возбуждено»',
          actionIcon: AlgIcons.swapHoriz,
          onAction: () => taps++,
        ),
      );

      expect(
        tester.widget<TextLink>(find.byType(TextLink)).icon,
        AlgIcons.swapHoriz,
      );
      await tester.tap(find.text('Изменить статус на «Не возбуждено»'));
      expect(taps, 1);
    });

    testWidgets('без onAction кнопки нет, без условия — плашки нет', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const StepCard(number: 1, title: 'Шаг', actionLabel: 'Пришёл ответ'),
      );

      expect(find.byType(TextLink), findsNothing);
      expect(find.byIcon(AlgIcons.subdirectoryArrowRight), findsNothing);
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

  group('Карточки плана', () {
    testWidgets('SummaryCard: текст и метрики; «—» — onSurfaceMuted', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const SummaryCard(
          text: 'Резюме',
          metrics: <MetricItem>[
            MetricItem(value: '3', label: 'шага'),
            MetricItem(value: '—', label: 'документов', isMuted: true),
          ],
        ),
      );

      expect(find.text('Резюме'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('—')).style?.color,
        AlgColors.light.onSurfaceMuted,
      );
    });

    testWidgets('WarningCard: gavel на каждую строку', (tester) async {
      await pumpKit(
        tester,
        const WarningCard(items: <String>['Первое', 'Второе']),
      );

      expect(find.byIcon(AlgIcons.gavel), findsNWidgets(2));
    });

    testWidgets('ExplanationCard: заголовок капсом', (tester) async {
      await pumpKit(
        tester,
        const ExplanationCard(title: 'Почему', text: 'Потому'),
      );

      expect(find.text('ПОЧЕМУ'), findsOneWidget);
      expect(find.text('Потому'), findsOneWidget);
    });
  });
}
