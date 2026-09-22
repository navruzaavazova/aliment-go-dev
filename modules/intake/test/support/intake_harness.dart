import 'package:common_base/di.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/sync_outcome.dart';
import 'package:intake/domain/usecases/save_intake_step_use_case.dart';
import 'package:intake/presentation/children/children_screen.dart';
import 'package:intake/presentation/enforcement/enforcement_screen.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:intake/presentation/parties/parties_screen.dart';
import 'package:intake/presentation/submissions/submissions_screen.dart';
import 'package:intake/presentation/writ/writ_screen.dart';
import 'package:mocktail/mocktail.dart';

import 'fake_routers.dart';
import 'intake_mocks.dart';
import 'intake_test_module.dart';
import 'pump_intake.dart';

/// Всё, что нужно виджет-тесту шага анкеты: моки, роутер, DI-модуль
/// и готовые пампы экранов.
///
/// Один экземпляр на тест: `setUp(() async => harness = await IntakeHarness.setUp())`.
class IntakeHarness {
  IntakeHarness._() {
    // Сохранение шага по умолчанию проходит, отправка на выходе из анкеты
    // уходит в дело [caseId]; сбой тест стабит сам.
    when(() => mocks.saveStep(any()))
        .thenAnswer((_) async => const Result<AppFailure, void>.success(null));
    when(() => mocks.syncDraft(any())).thenAnswer(
      (_) async => const Result<AppFailure, SyncOutcome>.success(
        SyncSynced(caseId, caseTitle: caseTitle),
      ),
    );
  }

  /// Сброс DI — асинхронный: не дождаться его значит получить сброс
  /// посреди теста, когда скоуп экрана уже поднят.
  static Future<IntakeHarness> setUp() async {
    await GetIt.instance.reset();
    BaseDiModule.resetLaunchedScopes();
    registerFallbackValue(const EmptyUseCaseParams());
    registerFallbackValue(
      const SaveIntakeStepParams(
        draft: IntakeDraft(),
        step: IntakeStep.parties,
      ),
    );

    return IntakeHarness._();
  }

  /// Дело, в которое по умолчанию уходит анкета.
  static const caseId = 'case-1';
  static const caseTitle = 'Дело о взыскании алиментов';

  final IntakeMocks mocks = IntakeMocks();
  final FakeIntakeStepRouter router = FakeIntakeStepRouter();

  late final IntakeTestDiModule module = IntakeTestDiModule(mocks);

  /// Сессия анкеты из скоупа экрана — живёт, пока открыт шаг.
  IntakeSession get session => module.get<IntakeSession>();

  void dispose() => mocks.syncService.dispose();

  /// Шаг, как его открывает анкета: скоуп уже поднят корнем анкеты,
  /// в сессии — черновик [draft].
  Future<void> pumpStep(
    WidgetTester tester,
    Widget screen, {
    IntakeDraft draft = const IntakeDraft(),
    double textScale = 1,
    Size surfaceSize = intakeSurfaceSize,
  }) async {
    module.pushScope();
    addTearDown(module.popScope);
    session.restore(draft);

    await pumpIntake(
      tester,
      screen,
      textScale: textScale,
      surfaceSize: surfaceSize,
    );
  }

  Future<void> pumpParties(
    WidgetTester tester, {
    IntakeDraft draft = const IntakeDraft(),
    double textScale = 1,
    Size surfaceSize = intakeSurfaceSize,
  }) => pumpStep(
    tester,
    PartiesScreen(router: router, module: module),
    draft: draft,
    textScale: textScale,
    surfaceSize: surfaceSize,
  );

  Future<void> pumpChildren(
    WidgetTester tester, {
    IntakeDraft draft = const IntakeDraft(),
    double textScale = 1,
    Size surfaceSize = intakeSurfaceSize,
  }) => pumpStep(
    tester,
    ChildrenScreen(router: router, module: module),
    draft: draft,
    textScale: textScale,
    surfaceSize: surfaceSize,
  );

  Future<void> pumpWrit(
    WidgetTester tester, {
    IntakeDraft draft = const IntakeDraft(),
    double textScale = 1,
    Size surfaceSize = intakeSurfaceSize,
  }) => pumpStep(
    tester,
    WritScreen(router: router, module: module),
    draft: draft,
    textScale: textScale,
    surfaceSize: surfaceSize,
  );

  Future<void> pumpEnforcement(
    WidgetTester tester, {
    IntakeDraft draft = const IntakeDraft(),
    double textScale = 1,
    Size surfaceSize = intakeSurfaceSize,
  }) => pumpStep(
    tester,
    EnforcementScreen(router: router, module: module),
    draft: draft,
    textScale: textScale,
    surfaceSize: surfaceSize,
  );

  Future<void> pumpSubmissions(
    WidgetTester tester, {
    IntakeDraft draft = const IntakeDraft(),
    double textScale = 1,
    Size surfaceSize = intakeSurfaceSize,
  }) => pumpStep(
    tester,
    SubmissionsScreen(router: router, module: module),
    draft: draft,
    textScale: textScale,
    surfaceSize: surfaceSize,
  );
}
