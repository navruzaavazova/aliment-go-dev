import 'dart:async';

import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_route.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/sync_outcome.dart';
import 'package:intake/presentation/debtor/debtor_view.dart';
import 'package:intake/presentation/enforcement/enforcement_view.dart';
import 'package:intake/presentation/flow/intake_motion.dart';
import 'package:intake/presentation/submissions/submissions_view.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/intake_harness.dart';

/// Анкета одним экраном (D55): шапка и кнопка стоят, меняется тело шага.
///
/// Опорный шаг — S4.4: с суммой долга (обязательна, AG-0024) и регионом
/// (обязателен, D67) он проходит «Дальше», следующий — S4.6 «О должнике»;
/// тот проходит пустым, и за ним — S4.5.
void main() {
  const withDebt = IntakeDraft(
    enforcement: EnforcementDraft(debtAmount: 100000, region: '77'),
  );

  late IntakeHarness harness;

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  double progress(WidgetTester tester) =>
      tester.widget<StepProgress>(find.byType(StepProgress)).value;

  Finder ospName() => find.descendant(
    of: find.ancestor(
      of: find.text('Название отдела'),
      matching: find.byType(AppTextField),
    ),
    matching: find.byType(EditableText),
  );

  Future<void> tapAction(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  group('оболочка', () {
    testWidgets('«Дальше»: шапка и панель те же, тело и заголовок — новые', (
      tester,
    ) async {
      await harness.pumpEnforcement(tester, draft: withDebt);
      final header = tester.element(find.byType(ScreenHeader));
      final bar = tester.element(find.byType(StickyActionBar));
      expect(
        progress(tester),
        IntakeRoute.full.progress(IntakeStep.enforcement),
      );

      await tapAction(tester, 'Дальше');

      expect(harness.stepOf(tester), IntakeStep.debtor);
      expect(tester.element(find.byType(ScreenHeader)), same(header));
      expect(tester.element(find.byType(StickyActionBar)), same(bar));
      expect(find.byType(EnforcementView), findsNothing);
      expect(find.byType(DebtorView), findsOneWidget);
      expect(find.text('О должнике'), findsOneWidget);
      expect(find.text('Анкета · шаг 6 из 7'), findsOneWidget);
      expect(progress(tester), IntakeRoute.full.progress(IntakeStep.debtor));
    });

    testWidgets('S4.6 пустым → S4.5: шаг 7 из 7, прогресс 1', (tester) async {
      await harness.pumpDebtor(tester, draft: withDebt);

      await tapAction(tester, 'Дальше');

      expect(harness.stepOf(tester), IntakeStep.submissions);
      expect(find.byType(DebtorView), findsNothing);
      expect(find.byType(SubmissionsView), findsOneWidget);
      expect(find.text('Что уже подавалось'), findsOneWidget);
      expect(find.text('Анкета · шаг 7 из 7'), findsOneWidget);
      expect(progress(tester), 1);
    });

    testWidgets('S4.5 — подпись кнопки «Ничего не подавали — к ситуации»', (
      tester,
    ) async {
      await harness.pumpDebtor(tester, draft: withDebt);

      await tapAction(tester, 'Дальше');

      expect(find.text('Ничего не подавали — к ситуации'), findsOneWidget);
      expect(find.text('Дальше'), findsNothing);
    });

    testWidgets('S4.5 → ситуация, анкета остаётся на S4.5', (tester) async {
      await harness.pumpSubmissions(tester);

      await tapAction(tester, 'Ничего не подавали — к ситуации');

      expect(harness.router.situationCalls, 1);
      expect(harness.stepOf(tester), IntakeStep.submissions);
    });

    testWidgets('невалидный шаг: ни шаг, ни прогресс не двигаются', (
      tester,
    ) async {
      await harness.pumpParties(tester);

      await tapAction(tester, 'Дальше');

      expect(harness.stepOf(tester), IntakeStep.parties);
      expect(progress(tester), IntakeRoute.full.progress(IntakeStep.parties));
      expect(find.text('Без ФИО документ не примут'), findsWidgets);
    });

    testWidgets('перезапуск посреди анкеты — сразу на шаге, без сдвига', (
      tester,
    ) async {
      await harness.pumpStep(tester, IntakeStep.writ, disableAnimations: false);

      expect(find.text('Исполнительный документ'), findsOneWidget);
      expect(find.text('Анкета · шаг 4 из 7'), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('«назад»', () {
    testWidgets('стрелка — предыдущий шаг с введённым', (tester) async {
      await harness.pumpEnforcement(tester, draft: withDebt);
      await tester.enterText(ospName(), 'ОСП по ЦАО');
      await tapAction(tester, 'Дальше');

      await tester.tap(find.byType(IconCircleButton));
      await tester.pumpAndSettle();

      expect(harness.stepOf(tester), IntakeStep.enforcement);
      expect(find.text('ОСП по ЦАО'), findsOneWidget);
      expect(
        progress(tester),
        IntakeRoute.full.progress(IntakeStep.enforcement),
      );
      expect(find.text('Дальше'), findsOneWidget);
    });

    testWidgets('системная «назад» — тоже шаг назад, анкета остаётся', (
      tester,
    ) async {
      await harness.pumpEnforcement(tester, draft: withDebt);
      await tester.enterText(ospName(), 'ОСП по ЦАО');
      await tapAction(tester, 'Дальше');

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(harness.stepOf(tester), IntakeStep.enforcement);
      expect(find.text('ОСП по ЦАО'), findsOneWidget);
      expect(harness.router.closeCalls, 0);
    });

    testWidgets('с S4.5 — S4.6 с введённым, с S4.6 — S4.4', (tester) async {
      await harness.pumpDebtor(tester, draft: withDebt);
      await tester.tap(find.text('Пенсионер'));
      await tapAction(tester, 'Дальше');
      expect(harness.stepOf(tester), IntakeStep.submissions);

      await tester.tap(find.byType(IconCircleButton));
      await tester.pumpAndSettle();

      expect(harness.stepOf(tester), IntakeStep.debtor);
      expect(
        tester
            .widget<FilterPill>(find.widgetWithText(FilterPill, 'Пенсионер'))
            .selected,
        isTrue,
      );

      await tester.tap(find.byType(IconCircleButton));
      await tester.pumpAndSettle();

      expect(harness.stepOf(tester), IntakeStep.enforcement);
    });

    testWidgets('с шага статуса — выход из анкеты, шаг не меняется', (
      tester,
    ) async {
      await harness.pumpStep(tester, IntakeStep.status);

      await tester.tap(find.byType(IconCircleButton));
      await tester.pumpAndSettle();

      expect(harness.router.closeCalls, 1);
      expect(harness.stepOf(tester), IntakeStep.status);
    });

    testWidgets('с S4.1 — шаг статуса (D73)', (tester) async {
      await harness.pumpParties(tester);

      await tester.tap(find.byType(IconCircleButton));
      await tester.pumpAndSettle();

      expect(harness.router.closeCalls, 0);
      expect(harness.stepOf(tester), IntakeStep.status);
      expect(find.text('Анкета · шаг 1 из 7'), findsOneWidget);
    });
  });

  group('сохранение в полёте', () {
    testWidgets('двойное «Дальше» — один переход, кнопка крутится', (
      tester,
    ) async {
      final saving = Completer<Result<AppFailure, void>>();
      when(() => harness.mocks.saveStep(any()))
          .thenAnswer((_) => saving.future);
      await harness.pumpEnforcement(tester, draft: withDebt);

      await tester.tap(find.text('Дальше'));
      await tester.pump();
      await tester.tap(find.byType(AppButton).last, warnIfMissed: false);
      await tester.pump();

      expect(
        tester.widget<AppButton>(find.byType(AppButton).last).isLoading,
        isTrue,
      );
      verify(() => harness.mocks.saveStep(any())).called(1);

      saving.complete(const Result.success(null));
      await tester.pumpAndSettle();

      expect(harness.stepOf(tester), IntakeStep.debtor);
      expect(
        tester.widget<AppButton>(find.byType(AppButton).last).isLoading,
        isFalse,
      );
    });

    testWidgets('«назад» во время сохранения ждёт', (tester) async {
      final saving = Completer<Result<AppFailure, void>>();
      when(() => harness.mocks.saveStep(any()))
          .thenAnswer((_) => saving.future);
      await harness.pumpEnforcement(tester, draft: withDebt);

      await tester.tap(find.text('Дальше'));
      await tester.pump();
      await tester.tap(find.byType(IconCircleButton));
      await tester.pump();

      expect(harness.stepOf(tester), IntakeStep.enforcement);

      saving.complete(const Result.success(null));
      await tester.pumpAndSettle();
      expect(harness.stepOf(tester), IntakeStep.debtor);
    });
  });

  group('сумма долга обязательна (AG-0024)', () {
    testWidgets('старый черновик на S4.5 без суммы открывается на S4.4', (
      tester,
    ) async {
      await harness.pumpStep(
        tester,
        IntakeStep.submissions,
        draft: const IntakeDraft(
          completedSteps: {
            IntakeStep.parties,
            IntakeStep.children,
            IntakeStep.writ,
            IntakeStep.enforcement,
          },
        ),
        fillEnforcement: false,
      );

      expect(harness.stepOf(tester), IntakeStep.enforcement);

      await tapAction(tester, 'Дальше');

      expect(harness.stepOf(tester), IntakeStep.enforcement);
      expect(find.text('Укажите сумму, можно примерную'), findsOneWidget);
      expect(harness.router.situationCalls, 0);
    });
  });

  group('возврат на S4.6 (AG-0025)', () {
    const beforeDebtorStep = {
      IntakeStep.parties,
      IntakeStep.children,
      IntakeStep.writ,
      IntakeStep.enforcement,
    };

    testWidgets('старый черновик на S4.5 без S4.6 открывается на S4.6', (
      tester,
    ) async {
      await harness.pumpStep(
        tester,
        IntakeStep.submissions,
        draft: const IntakeDraft(completedSteps: beforeDebtorStep),
        completeDebtor: false,
      );

      expect(harness.stepOf(tester), IntakeStep.debtor);
      expect(find.text('Анкета · шаг 6 из 7'), findsOneWidget);

      await tapAction(tester, 'Дальше');

      expect(harness.stepOf(tester), IntakeStep.submissions);
      expect(harness.router.situationCalls, 0);
    });

    testWidgets('без суммы долга и без S4.6 — сначала S4.4, с него на S4.6', (
      tester,
    ) async {
      await harness.pumpStep(
        tester,
        IntakeStep.submissions,
        draft: const IntakeDraft(
          completedSteps: beforeDebtorStep,
          enforcement: EnforcementDraft(region: '77'),
        ),
        fillEnforcement: false,
        completeDebtor: false,
      );
      expect(harness.stepOf(tester), IntakeStep.enforcement);

      final amount = find.descendant(
        of: find.byType(AmountField),
        matching: find.byType(EditableText),
      );
      await tester.ensureVisible(amount);
      await tester.enterText(amount, '100000');
      await tapAction(tester, 'Дальше');

      expect(harness.stepOf(tester), IntakeStep.debtor);
    });

    testWidgets('S4.6 пройден — черновик открывается на S4.5', (tester) async {
      await harness.pumpStep(
        tester,
        IntakeStep.submissions,
        draft: const IntakeDraft(
          completedSteps: {...beforeDebtorStep, IntakeStep.debtor},
        ),
      );

      expect(harness.stepOf(tester), IntakeStep.submissions);
    });
  });

  group('движение', () {
    testWidgets('вперёд: старое тело уходит влево, новое приходит справа', (
      tester,
    ) async {
      await harness.pumpStep(
        tester,
        IntakeStep.enforcement,
        draft: withDebt,
        disableAnimations: false,
      );
      final width = tester.getSize(find.byType(EnforcementView)).width;

      await tester.tap(find.text('Дальше'));
      await tester.pump();
      await tester.pump();
      await tester.pump(IntakeMotion.step ~/ 2);

      final leaving = tester.getTopLeft(find.byType(EnforcementView)).dx;
      final coming = tester.getTopLeft(find.byType(DebtorView)).dx;
      expect(leaving, inExclusiveRange(-width, 0));
      expect(coming, inExclusiveRange(0, width));

      await tester.pumpAndSettle();
      expect(find.byType(EnforcementView), findsNothing);
      expect(tester.getTopLeft(find.byType(DebtorView)).dx, 0);
    });

    testWidgets('назад: зеркально', (tester) async {
      await harness.pumpStep(
        tester,
        IntakeStep.submissions,
        draft: withDebt,
        disableAnimations: false,
      );

      await tester.tap(find.byType(IconCircleButton));
      await tester.pump();
      await tester.pump(IntakeMotion.step ~/ 2);

      expect(
        tester.getTopLeft(find.byType(SubmissionsView)).dx,
        greaterThan(0),
      );
      expect(tester.getTopLeft(find.byType(DebtorView)).dx, lessThan(0));
      await tester.pumpAndSettle();
    });

    testWidgets('«назад» и сразу «Дальше» — кнопка не залипает', (
      tester,
    ) async {
      await harness.pumpStep(
        tester,
        IntakeStep.submissions,
        draft: withDebt,
        disableAnimations: false,
      );

      await tester.tap(find.byType(IconCircleButton));
      await tester.pump();
      await tester.pump(IntakeMotion.step ~/ 4);
      await tester.tap(find.text('Дальше'));
      await tester.pumpAndSettle();

      expect(harness.stepOf(tester), IntakeStep.submissions);
      expect(
        tester.widget<AppButton>(find.byType(AppButton).last).isLoading,
        isFalse,
      );
      expect(find.byType(DebtorView), findsNothing);
    });
  });

  group('отправка', () {
    testWidgets('дело удалено: диалог, «Понятно» — выход из анкеты', (
      tester,
    ) async {
      await harness.pumpEnforcement(tester, draft: withDebt);

      harness.mocks.syncService.emit(const SyncCaseGone());
      await tester.pumpAndSettle();

      expect(find.text('Дело удалено'), findsOneWidget);
      expect(
        find.text(
          'Его удалили на другом устройстве. '
          'Заполненные данные анкеты не сохранились.',
        ),
        findsOneWidget,
      );
      expect(harness.router.leaveCalls, 0);

      await tester.tap(find.text('Понятно'));
      await tester.pumpAndSettle();

      expect(harness.router.caseGoneShown, 1);
      expect(harness.router.leaveCalls, 1);
    });

    testWidgets('уход с экрана — повтор отправки на выходе', (tester) async {
      await harness.pumpEnforcement(tester, draft: withDebt);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      verify(() => harness.mocks.syncDraft(any())).called(2);
    });
  });
}
