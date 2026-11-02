import 'package:alimony_core/alimony_core.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/debtor_draft.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/usecases/save_intake_status_use_case.dart';
import 'package:intake/presentation/shared/intake_dialogs.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/intake_harness.dart';

void main() {
  late IntakeHarness harness;

  setUp(() async {
    harness = await IntakeHarness.setUp();
    registerFallbackValue(
      const SaveIntakeStatusParams(
        draft: IntakeDraft(),
        status: EnforcementStatus.active,
      ),
    );
    when(() => harness.mocks.saveStatus(any())).thenAnswer((invocation) async {
      final params =
          invocation.positionalArguments.single as SaveIntakeStatusParams;
      final changed = params.draft.withStatusChanged(params.status);

      return Result.success(
        changed.copyWith(
          step: IntakeStep.parties,
          completedSteps: {...changed.completedSteps, IntakeStep.status},
        ),
      );
    });
  });
  tearDown(() => harness.dispose());

  const filled = IntakeDraft(
    completedSteps: {
      IntakeStep.status,
      IntakeStep.parties,
      IntakeStep.children,
      IntakeStep.writ,
      IntakeStep.enforcement,
      IntakeStep.debtor,
    },
    enforcement: EnforcementDraft(
      status: EnforcementStatus.active,
      debtAmount: 1000,
      region: '77',
    ),
    debtor: DebtorDraft(wanted: YesNoUnknown.yes),
  );

  testWidgets('новая анкета: шаг 1 из 7, три статуса и ссылка на базу', (
    tester,
  ) async {
    when(harness.mocks.links.openFsspDatabase).thenAnswer((_) async {});
    await harness.pumpStep(tester, IntakeStep.status);

    expect(find.text('Анкета · шаг 1 из 7'), findsOneWidget);
    expect(find.text('Исполнительное производство'), findsOneWidget);
    expect(find.text('Возбуждено'), findsOneWidget);
    expect(find.text('Не возбуждено'), findsOneWidget);
    expect(find.text('Окончено'), findsOneWidget);
    expect(find.text('Не знаю'), findsNothing);

    await tester.tap(find.text('Проверить в базе ФССП'));
    await tester.pump();

    verify(harness.mocks.links.openFsspDatabase).called(1);
  });

  testWidgets('вопрос и пояснение над чипсами, крупный шрифт на 360 (ревью)', (
    tester,
  ) async {
    await harness.pumpStep(
      tester,
      IntakeStep.status,
      textScale: 1.6,
      surfaceSize: const Size(360, 640),
    );

    expect(find.byType(StepHero), findsOneWidget);
    expect(find.text('Что с исполнительным производством?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('без выбора «Дальше» — ошибка, шаг не меняется', (tester) async {
    await harness.pumpStep(tester, IntakeStep.status);

    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    expect(find.text('Выберите, что с производством'), findsOneWidget);
    expect(harness.stepOf(tester), IntakeStep.status);
  });

  testWidgets('«Окончено» — дальше стороны, шаг 2 из 5', (tester) async {
    await harness.pumpStep(tester, IntakeStep.status);

    await tester.tap(find.text('Окончено'));
    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    expect(harness.stepOf(tester), IntakeStep.parties);
    expect(find.text('Анкета · шаг 2 из 5'), findsOneWidget);
  });

  testWidgets('смена статуса в заполненной анкете — через диалог', (
    tester,
  ) async {
    harness.router.nextStatusChangeAnswer = false;
    await harness.pumpStep(tester, IntakeStep.status, draft: filled);

    await tester.tap(find.text('Не возбуждено'));
    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    expect(harness.router.statusChangeAsked, 1);
    expect(harness.stepOf(tester), IntakeStep.status);
    verifyNever(() => harness.mocks.saveStatus(any()));
    // «Отмена» — выбран прежний «Возбуждено».
    expect(
      tester
          .widget<FilterPill>(find.widgetWithText(FilterPill, 'Возбуждено'))
          .selected,
      isTrue,
    );

    await tester.tap(find.text('Не возбуждено'));
    await tester.pump();

    harness.router.nextStatusChangeAnswer = true;
    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    expect(harness.router.statusChangeAsked, 2);
    expect(harness.stepOf(tester), IntakeStep.parties);
    expect(harness.session.draft.debtor, const DebtorDraft());
  });

  testWidgets('диалог смены статуса: тексты и две кнопки', (tester) async {
    await harness.pumpStep(tester, IntakeStep.status);
    final context = tester.element(find.byType(Scaffold).first);

    final answer = IntakeDialogs.confirmStatusChange(context);
    await tester.pumpAndSettle();

    expect(find.text('Сменить статус производства?'), findsOneWidget);
    expect(find.text('Сменить'), findsOneWidget);
    expect(find.text('Отмена'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/status_change_dialog.png'),
    );

    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();

    expect(await answer, isFalse);
    expect(find.byType(ConfirmDialog), findsNothing);
  });
}
