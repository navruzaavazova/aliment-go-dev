import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:situation/domain/entities/situation_draft.dart';
import 'package:situation/domain/entities/situation_hint.dart';
import 'package:situation/domain/entities/submit_outcome.dart';
import 'package:situation/presentation/situation_screen.dart';

import '../support/situation_harness.dart';

/// Снимки S5 — только светлая тема (D48), корпус макета 402 × 874.
/// 360 × 640 и шрифт ×2 — widget-тестами на переполнение и руками.
void main() {
  late SituationHarness harness;

  setUp(() async => harness = await SituationHarness.setUp());

  const situation =
      'Производство возбуждено в июне 2024. Пристав Смирнова за год ничего '
      'не сделала: на ходатайство о расчёте прислала отписку, на заявление '
      'о ходе — молчит. Бывший муж официально не работает, но ездит на новой '
      'машине. Алименты не платит больше двух лет.';

  Future<void> expectGolden(String name) => expectLater(
    find.byType(SituationScreen),
    matchesGoldenFile('goldens/situation_$name.png'),
  );

  void whenDraft(SituationDraft draft) => when(
    () => harness.mocks.readDraft(any()),
  ).thenAnswer((_) async => Result<AppFailure, SituationDraft?>.success(draft));

  testWidgets('пусто', (tester) async {
    await harness.pump(tester);

    await expectGolden('empty');
  });

  testWidgets('производства нет — только поле (D73)', (tester) async {
    await harness.pump(tester, isPending: true, hints: SituationHintSet.none);

    await expectGolden('no_hints');
  });

  testWidgets('после анкеты, дела нет — «Новое дело» (D51)', (tester) async {
    await harness.pump(tester, isPending: true);

    await expectGolden('new_case');
  });

  testWidgets('короткий текст — подсказка', (tester) async {
    whenDraft(const SituationDraft(text: 'Пристав молчит'));
    await harness.pump(tester);

    await expectGolden('short');
  });

  testWidgets('заполнено, отмечены чипсы', (tester) async {
    whenDraft(
      const SituationDraft(
        text: situation,
        hints: {SituationHint.bailiffInactive, SituationHint.hidesIncome},
      ),
    );
    await harness.pump(tester);

    await expectGolden('filled');
  });

  /// Поле выше экрана — прокрутить к счётчику под ним.
  Future<void> scrollToCounter(WidgetTester tester) async {
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -3000),
    );
    await tester.pumpAndSettle();
  }

  final long = List<String>.filled(10, situation).join(' ');

  testWidgets('у предела — счётчик error, кнопка активна', (tester) async {
    whenDraft(SituationDraft(text: long.substring(0, 1950)));
    await harness.pump(tester);
    await scrollToCounter(tester);

    await expectGolden('near_limit');
  });

  // «Прошлая ситуация» длиннее поля: кнопка выключена, счётчик красный.
  testWidgets('сверх предела — кнопка выключена', (tester) async {
    whenDraft(SituationDraft(text: long.substring(0, 2050)));
    await harness.pump(tester);
    await scrollToCounter(tester);

    await expectGolden('over_limit');
  });

  testWidgets('«Это не так» — черновик и строка «Неверно» (D58)', (
    tester,
  ) async {
    whenDraft(const SituationDraft(text: situation));
    await harness.pump(
      tester,
      disputedAssumption:
          'Исходим из того, что должник не работает официально.',
    );

    await expectGolden('correction');
  });

  testWidgets('отправка в полёте', (tester) async {
    when(() => harness.mocks.submit(any())).thenAnswer(
      (_) => Future<Result<AppFailure, SubmitOutcome>>.delayed(
        const Duration(seconds: 1),
        () => const Result.success(
          SubmitAccepted(caseId: 'case-1', turnId: 'turn-1'),
        ),
      ),
    );
    whenDraft(const SituationDraft(text: situation));
    await harness.pump(tester);

    await tester.tap(find.text('Разобрать ситуацию'));
    await tester.pump();
    await expectGolden('submitting');
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('стена аккаунта', (tester) async {
    when(() => harness.mocks.submit(any()))
        .thenAnswer((_) async => const Result.success(SubmitNeedsAccount()));
    whenDraft(const SituationDraft(text: situation));
    await harness.pump(tester);

    await tester.tap(find.text('Разобрать ситуацию'));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(Overlay).first,
      matchesGoldenFile('goldens/situation_wall.png'),
    );
  });
}
