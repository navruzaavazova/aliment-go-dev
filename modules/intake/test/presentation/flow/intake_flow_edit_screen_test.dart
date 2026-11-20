import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/case_edit_draft.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_target.dart';
import 'package:intake/domain/usecases/load_case_edit_draft_use_case.dart';
import 'package:intake/domain/usecases/save_intake_status_use_case.dart';
import 'package:intake/domain/usecases/submit_case_edit_use_case.dart';
import 'package:intake/presentation/flow/intake_flow_screen.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/intake_harness.dart';
import '../../support/intake_test_module.dart';
import '../../support/pump_intake.dart';
import '../../support/save_status_stub.dart';

/// Анкета готового дела на экране (D84): загрузка, ошибка загрузки,
/// патч в конце и его ошибки.
void main() {
  late IntakeHarness harness;
  late IntakeTestDiModule module;

  const target = IntakeCaseEdit(
    caseId: 'case-1',
    caseTitle: 'Дело о взыскании алиментов',
  );
  const loaded = IntakeDraft(
    enforcement: EnforcementDraft(status: EnforcementStatus.notOpened),
  );
  const loadedCase = CaseEditDraft(
    baseline: IntakeDraft(
      enforcement: EnforcementDraft(status: EnforcementStatus.closed),
    ),
    draft: loaded,
  );

  setUp(() async {
    harness = await IntakeHarness.setUp();
    module = IntakeTestDiModule(harness.mocks, target: target);
    registerFallbackValue(
      const LoadCaseEditDraftParams(
        caseId: 'case-1',
        status: EnforcementStatus.notOpened,
      ),
    );
    registerFallbackValue(
      const SubmitCaseEditParams(
        caseId: 'case-1',
        baseline: IntakeDraft(),
        draft: IntakeDraft(),
      ),
    );
    registerFallbackValue(
      const SaveIntakeStatusParams(
        draft: IntakeDraft(),
        status: EnforcementStatus.active,
      ),
    );
    when(() => harness.mocks.saveStatus(any())).thenAnswer(
      (invocation) async => Result.success(
        savedStatusDraft(
          invocation.positionalArguments.single as SaveIntakeStatusParams,
        ),
      ),
    );
  });
  tearDown(() => harness.dispose());

  Future<void> pump(WidgetTester tester) async {
    await pumpIntake(
      tester,
      IntakeFlowScreen(router: harness.router, module: module),
    );
    await tester.pump();
  }

  testWidgets(
    'загрузка — спиннер, затем шаг 1: только «Не возбуждено», выбрано; вопрос о листе пустой',
    (tester) async {
      final pending = Completer<Result<AppFailure, CaseEditDraft>>();
      when(() => harness.mocks.loadCaseDraft(any()))
          .thenAnswer((_) => pending.future);

      await pump(tester);
      expect(find.byType(Spinner), findsOneWidget);

      pending.complete(const Result.success(loadedCase));
      await tester.pumpAndSettle();

      expect(find.text('Анкета · шаг 1 из 4'), findsOneWidget);
      expect(
        find.text('Вы уже направляли исполнительный лист в ОСП?'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilterPill>(
              find.widgetWithText(FilterPill, 'Не возбуждено'),
            )
            .selected,
        isTrue,
      );
      // Другие статусы в правке не выбираются (D84, повторное ревью).
      expect(find.widgetWithText(FilterPill, 'Возбуждено'), findsNothing);
      expect(find.widgetWithText(FilterPill, 'Окончено'), findsNothing);
    },
  );

  testWidgets('нет сети — «Нет сети», «Повторить» грузит заново', (
    tester,
  ) async {
    when(() => harness.mocks.loadCaseDraft(any()))
        .thenAnswer((_) async => const Result.failure(NoConnectionFailure()));

    await pump(tester);
    await tester.pumpAndSettle();

    expect(find.text('Нет сети. Проверьте подключение'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/intake_edit_load_failed.png'),
    );

    when(() => harness.mocks.loadCaseDraft(any()))
        .thenAnswer((_) async => const Result.success(loadedCase));
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();

    expect(find.text('Анкета · шаг 1 из 4'), findsOneWidget);
  });

  testWidgets('«Да» → «Подача листа» → патч → ситуация', (tester) async {
    when(() => harness.mocks.loadCaseDraft(any()))
        .thenAnswer((_) async => const Result.success(loadedCase));
    when(() => harness.mocks.submitCaseEdit(any()))
        .thenAnswer((_) async => const Result.success(null));

    await pump(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Да, направлял(а)'));
    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();

    expect(find.text('Анкета · шаг 2 из 2'), findsOneWidget);
    await tester.tap(find.text('Почтой (заказным с уведомлением)'));
    await tester.enterText(find.byType(EditableText).first, '14.09.2026');
    await tester.tap(find.text('К описанию ситуации'));
    await tester.pumpAndSettle();

    verify(() => harness.mocks.submitCaseEdit(any())).called(1);
    expect(harness.router.situationCalls, 1);
    expect(harness.mocks.syncService.syncCalls, 0);
  });

  testWidgets('патч: завершено на другом устройстве — тост и назад', (
    tester,
  ) async {
    when(() => harness.mocks.loadCaseDraft(any()))
        .thenAnswer((_) async => const Result.success(loadedCase));
    when(() => harness.mocks.submitCaseEdit(any()))
        .thenAnswer((_) async => const Result.failure(CaseArchivedFailure()));

    await pump(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Да, направлял(а)'));
    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Лично через канцелярию (под штамп)'));
    await tester.enterText(find.byType(EditableText).first, '14.09.2026');
    await tester.tap(find.text('К описанию ситуации'));
    await tester.pump();

    expect(
      find.text(
        'Дело завершили на другом устройстве — изменения не сохранились',
      ),
      findsOneWidget,
    );
    expect(harness.router.closeCalls, 1);
    expect(harness.router.situationCalls, 0);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}
