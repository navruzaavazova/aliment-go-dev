import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

/// Шаг-отметка AG-0054 (SPEC §1, §8): три вида `StepMark` и место слота
/// `mark` в `StepCard`.
void main() {
  const answers = <StepMarkAnswer>[
    StepMarkAnswer(
      question: 'Арест наложен?',
      answer: 'Дата наложения ареста: 14.11.2026',
    ),
    StepMarkAnswer(question: 'Оценка проведена?', answer: 'Нет'),
  ];

  group('StepMark', () {
    testWidgets('ответов нет — только кнопка, нажатие', (tester) async {
      var taps = 0;
      await pumpKit(
        tester,
        StepMark(
          answers: const <StepMarkAnswer>[],
          label: 'Отметить',
          icon: AlgIcons.factCheck,
          caption: 'Вы отметили',
          onTap: () => taps++,
        ),
      );

      expect(find.text('ВЫ ОТМЕТИЛИ'), findsNothing);
      expect(find.byIcon(AlgIcons.factCheck), findsOneWidget);

      await tester.tap(find.text('Отметить'));

      expect(taps, 1);
    });

    testWidgets('ответы — панель капсом, строки и кнопка под ней', (
      tester,
    ) async {
      await pumpKit(
        tester,
        StepMark(
          answers: answers,
          label: 'Изменить отметку',
          icon: AlgIcons.edit,
          caption: 'Вы отметили',
          onTap: () {},
        ),
      );

      expect(find.text('ВЫ ОТМЕТИЛИ'), findsOneWidget);
      expect(find.text('Арест наложен?'), findsOneWidget);
      expect(find.text('Дата наложения ареста: 14.11.2026'), findsOneWidget);
      expect(find.text('Нет'), findsOneWidget);
      expect(
        tester.getRect(find.text('Изменить отметку')).top,
        greaterThan(tester.getRect(find.text('Нет')).bottom),
      );
    });

    testWidgets('строка читается «вопрос: ответ», капс — заголовок', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpKit(
        tester,
        const StepMark(
          answers: answers,
          label: 'Изменить отметку',
          icon: AlgIcons.edit,
          caption: 'Вы отметили',
        ),
      );

      expect(find.bySemanticsLabel('Оценка проведена?: Нет'), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Вы отметили')),
        matchesSemantics(label: 'Вы отметили', isHeader: true),
      );
      semantics.dispose();
    });

    testWidgets('только чтение — панель без кнопки', (tester) async {
      await pumpKit(
        tester,
        const StepMark(
          answers: answers,
          label: 'Изменить отметку',
          icon: AlgIcons.edit,
          caption: 'Вы отметили',
        ),
      );

      expect(find.text('ВЫ ОТМЕТИЛИ'), findsOneWidget);
      expect(find.text('Изменить отметку'), findsNothing);
      expect(find.byType(AppButton), findsNothing);
    });

    testWidgets('ни ответов, ни кнопки — пусто', (tester) async {
      await pumpKit(
        tester,
        const StepMark(
          answers: <StepMarkAnswer>[],
          label: 'Отметить',
          icon: AlgIcons.factCheck,
          caption: 'Вы отметили',
        ),
      );

      expect(find.text('Отметить'), findsNothing);
      expect(find.text('ВЫ ОТМЕТИЛИ'), findsNothing);
    });
  });
}
