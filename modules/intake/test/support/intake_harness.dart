import 'package:common_base/bloc.dart';
import 'package:common_base/di.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/catalog_sections.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/sync_outcome.dart';
import 'package:intake/domain/usecases/save_intake_step_use_case.dart';
import 'package:intake/presentation/document_picker/document_picker_screen.dart';
import 'package:intake/presentation/flow/bloc/intake_flow_bloc.dart';
import 'package:intake/presentation/flow/intake_flow_screen.dart';
import 'package:intake/presentation/flow/intake_flow_view.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:intake/presentation/region_picker/region_picker_screen.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';
import 'package:intake/presentation/submission_form/submission_form_screen.dart';
import 'package:mocktail/mocktail.dart';
import 'package:reference/reference.dart';

import 'catalog_fixture.dart';
import 'fake_routers.dart';
import 'intake_mocks.dart';
import 'intake_test_module.dart';
import 'pump_intake.dart';
import 'submission_form_test_module.dart';

/// Всё, что нужно виджет-тесту анкеты: моки, роутер, DI-модуль
/// и готовые пампы шагов — в оболочке анкеты, как в приложении.
///
/// Один экземпляр на тест: `setUp(() async => harness = await IntakeHarness.setUp())`.
class IntakeHarness {
  IntakeHarness._() {
    // Черновика нет, сохранение шага проходит, отправка на входе и выходе
    // уходит в дело [caseId]; иное тест стабит сам.
    when(() => mocks.readDraft(any())).thenAnswer(
      (_) async => const Result<AppFailure, IntakeDraft?>.success(null),
    );
    when(() => mocks.saveStep(any()))
        .thenAnswer((_) async => const Result<AppFailure, void>.success(null));
    when(() => mocks.syncDraft(any())).thenAnswer(
      (_) async => const Result<AppFailure, SyncOutcome>.success(
        SyncSynced(caseId, caseTitle: caseTitle),
      ),
    );
    when(() => mocks.saveSubmissions(any()))
        .thenAnswer((_) async => const Result<AppFailure, void>.success(null));
    when(() => mocks.loadCatalog(any())).thenAnswer(
      (_) async => Result<AppFailure, Catalog>.success(CatalogFixture.catalog),
    );
    when(() => mocks.loadDocumentCatalog(any())).thenAnswer(
      (_) async =>
          Result<AppFailure, CatalogSections>.success(CatalogFixture.sections),
    );
    when(mocks.links.openWantedRegistry).thenAnswer((_) async {});
    when(mocks.links.openFsspDatabase).thenAnswer((_) async {});
    when(() => mocks.links.openRegionSite(any())).thenAnswer((_) async {});
  }

  /// Сброс DI — асинхронный: не дождаться его значит получить сброс
  /// посреди теста, когда скоуп экрана уже поднят.
  static Future<IntakeHarness> setUp() async {
    await GetIt.instance.reset();
    BaseDiModule.resetLaunchedScopes();
    registerFallbackValue(const EmptyUseCaseParams());
    registerFallbackValue(<String>{});
    registerFallbackValue(Uri());
    registerFallbackValue(const IntakeDraft());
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
  final FakeIntakeFlowRouter router = FakeIntakeFlowRouter();
  final FakeSubmissionFormRouter formRouter = FakeSubmissionFormRouter();
  final FakeDocumentPickerRouter pickerRouter = FakeDocumentPickerRouter();
  final FakeRegionPickerRouter regionRouter = FakeRegionPickerRouter();

  late final IntakeTestDiModule module = IntakeTestDiModule(mocks);
  late final SubmissionFormTestDiModule formModule = SubmissionFormTestDiModule(
    mocks,
  );

  /// Сессия анкеты из скоупа экрана — живёт, пока открыта анкета.
  IntakeSession get session => module.get<IntakeSession>();

  void dispose() => mocks.syncService.dispose();

  /// Анкета, открытая на шаге [step] — как после перезапуска посреди
  /// анкеты: черновик [draft] читается из хранилища, шаг встаёт без
  /// анимации. Шапка, прогресс и кнопка — оболочки.
  Future<void> pumpStep(
    WidgetTester tester,
    IntakeStep step, {
    IntakeDraft draft = const IntakeDraft(),
    double textScale = 1,
    Size surfaceSize = intakeSurfaceSize,
    bool disableAnimations = true,
    bool fillEnforcement = true,
    bool completeDebtor = true,
    bool completeStatus = true,
  }) async {
    // Шаг после статуса без пройденного шага статуса анкета не откроет —
    // вернёт на шаг 1 (`IntakeDraft.resumeStep`, D73). Тестам шагов он
    // не важен: ставим пройденным, статус по умолчанию — «Возбуждено».
    // [completeStatus] `false` — проверить сам возврат.
    final needsStatus =
        completeStatus &&
        step != IntakeStep.status &&
        !draft.isCompleted(IntakeStep.status);
    final needsActive = needsStatus && draft.enforcement.status == null;
    // Шаг после S4.4 без суммы долга или региона анкета не откроет — вернёт
    // на S4.4 (`IntakeDraft.resumeStep`). Тестам S4.5 они не важны, ставим
    // их; [fillEnforcement] `false` — проверить сам возврат.
    final isBeyondEnforcement =
        fillEnforcement && step.index > IntakeStep.enforcement.index;
    final needsDebt =
        isBeyondEnforcement && draft.enforcement.debtAmount == null;
    final needsRegion = isBeyondEnforcement && draft.enforcement.region == null;
    // Так же с S4.6: шаг после него без пройденного S4.6 анкета вернёт
    // на S4.6. [completeDebtor] `false` — проверить сам возврат.
    final needsDebtor =
        completeDebtor &&
        step.index > IntakeStep.debtor.index &&
        !draft.isCompleted(IntakeStep.debtor);
    final opened = draft.copyWith(
      step: step,
      completedSteps: needsDebtor || needsStatus
          ? {
              ...draft.completedSteps,
              if (needsDebtor) IntakeStep.debtor,
              if (needsStatus) IntakeStep.status,
            }
          : null,
      enforcement: needsDebt || needsRegion || needsActive
          ? EnforcementDraft.fromJson({
              ...draft.enforcement.toJson(),
              if (needsDebt) 'debt_amount': 100000,
              if (needsRegion) 'region': '77',
              if (needsActive) 'status': 'active',
            })
          : null,
    );
    when(
      () => mocks.readDraft(any()),
    ).thenAnswer((_) async => Result<AppFailure, IntakeDraft?>.success(opened));

    await pumpIntake(
      tester,
      IntakeFlowScreen(router: router, module: module),
      textScale: textScale,
      surfaceSize: surfaceSize,
      disableAnimations: disableAnimations,
    );
    // Черновик читается асинхронно — ещё кадр, и шаг открыт.
    await tester.pump();
  }

  /// Шаг, на котором сейчас анкета.
  IntakeStep stepOf(WidgetTester tester) => tester
      .element(find.byType(IntakeFlowView))
      .read<IntakeFlowBloc>()
      .state
      .step;

  Future<void> pumpParties(
    WidgetTester tester, {
    IntakeDraft draft = const IntakeDraft(),
    double textScale = 1,
    Size surfaceSize = intakeSurfaceSize,
  }) => pumpStep(
    tester,
    IntakeStep.parties,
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
    IntakeStep.children,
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
    IntakeStep.writ,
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
    IntakeStep.enforcement,
    draft: draft,
    textScale: textScale,
    surfaceSize: surfaceSize,
  );

  Future<void> pumpDebtor(
    WidgetTester tester, {
    IntakeDraft draft = const IntakeDraft(),
    double textScale = 1,
    Size surfaceSize = intakeSurfaceSize,
  }) => pumpStep(
    tester,
    IntakeStep.debtor,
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
    IntakeStep.submissions,
    draft: draft,
    textScale: textScale,
    surfaceSize: surfaceSize,
  );

  /// Форма подачи S4.5b — отдельный роут поверх анкеты или S9, без
  /// оболочки, со своим DI.
  Future<void> pumpSubmissionForm(
    WidgetTester tester,
    SubmissionFormArgs args, {
    double textScale = 1,
    Size surfaceSize = intakeSurfaceSize,
  }) async {
    await pumpIntake(
      tester,
      SubmissionFormScreen(args: args, router: formRouter, module: formModule),
      textScale: textScale,
      surfaceSize: surfaceSize,
    );
  }

  /// Каталог S4.5a; [currentId] — из «Изменить» в форме.
  Future<void> pumpDocumentPicker(
    WidgetTester tester, {
    String? currentId,
    double textScale = 1,
    Size surfaceSize = intakeSurfaceSize,
  }) async {
    await pumpIntake(
      tester,
      DocumentPickerScreen(
        router: pickerRouter,
        currentId: currentId,
        module: module,
      ),
      textScale: textScale,
      surfaceSize: surfaceSize,
    );
    // Каталог грузится асинхронно — ещё кадр, и список на месте; ещё
    // один — прокрутка к документу формы после первого кадра.
    for (var frame = 0; frame < 2; frame++) {
      await tester.pump();
    }
  }

  /// Выбор региона S4.4; [currentCode] — регион в поле.
  Future<void> pumpRegionPicker(
    WidgetTester tester, {
    String? currentCode,
    double textScale = 1,
    Size surfaceSize = intakeSurfaceSize,
  }) async {
    await pumpIntake(
      tester,
      RegionPickerScreen(
        router: regionRouter,
        currentCode: currentCode,
        module: module,
      ),
      textScale: textScale,
      surfaceSize: surfaceSize,
    );
    // Прокрутка к отмеченному — после первого кадра.
    await tester.pump();
  }
}
