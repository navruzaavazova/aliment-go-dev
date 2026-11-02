import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

/// `StepHero` отдельно от снимков секций галереи: те плывут от рендеринга
/// и не перегенерируются в задачах фич.
void main() {
  const hero = StepHero(
    icon: AlgIcons.gavel,
    title: 'Что с исполнительным производством?',
    text: 'От ответа зависят следующие вопросы анкеты.',
  );

  testWidgets('вопрос и пояснение по центру, иконка не читается', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpKit(tester, hero);

    expect(find.text('Что с исполнительным производством?'), findsOneWidget);
    expect(
      tester
          .widget<Text>(
            find.text('От ответа зависят следующие вопросы анкеты.'),
          )
          .textAlign,
      TextAlign.center,
    );
    expect(find.bySemanticsLabel(RegExp('gavel')), findsNothing);
    handle.dispose();
  });

  testWidgets('появляется анимацией, без пояснения — только вопрос', (
    tester,
  ) async {
    await pumpKit(
      tester,
      const StepHero(icon: AlgIcons.gavel, title: 'Вопрос'),
      settle: false,
    );

    final opacity = tester.widget<Opacity>(find.byType(Opacity));
    expect(opacity.opacity, lessThan(1));

    await tester.pumpAndSettle();
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 1);
    expect(find.byType(Text), findsOneWidget);
  });

  testWidgets('снимок — светлая тема (D48)', (tester) async {
    await pumpKit(
      tester,
      const Center(child: hero),
      surfaceSize: const Size(390, 320),
    );

    await expectLater(
      find.byType(StepHero),
      matchesGoldenFile('goldens/step_hero.png'),
    );
  });
}
