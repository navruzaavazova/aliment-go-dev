import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:cases/di/case_hub_di_module.dart';
import 'package:cases/di/cases_di_module.dart';
import 'package:cases/domain/entities/complaint_target.dart';
import 'package:cases/domain/usecases/load_case_hub_use_case.dart';
import 'package:cases/domain/usecases/load_cases_use_case.dart';
import 'package:cases/domain/usecases/resolve_complaint_use_case.dart';
import 'package:cases/domain/usecases/start_new_case_use_case.dart';
import 'package:cases/presentation/actions/rename/bloc/rename_case_bloc.dart';
import 'package:cases/presentation/cases/bloc/cases_bloc.dart';
import 'package:cases/presentation/cases/cases_screen.dart';
import 'package:cases/presentation/hub/bloc/case_hub_bloc.dart';
import 'package:cases/presentation/hub/case_hub_screen.dart';
import 'package:cases/router/case_hub_router.dart';
import 'package:cases/router/cases_router.dart';
import 'package:common_base/di.dart';
import 'package:common_base/localization.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ui_kit/ui_kit.dart';

import 'cases_fakes.dart';

export 'cases_fakes.dart';

class MockLoadCases extends Mock implements LoadCasesUseCase {}

class MockStartNewCase extends Mock implements StartNewCaseUseCase {}

class MockResolveComplaint extends Mock implements ResolveComplaintUseCase {}

class MockLoadCaseHub extends Mock implements LoadCaseHubUseCase {}

/// Роутер S2-регистратор: запоминает переходы строкой.
class FakeCasesRouter implements CasesRouter {
  final List<String> calls = <String>[];

  @override
  void openCase(BuildContext context, {required String caseId}) =>
      calls.add('case:$caseId');

  @override
  void openTurn(
    BuildContext context, {
    required String caseId,
    required String turnId,
  }) => calls.add('turn:$caseId:$turnId');

  @override
  void openPlan(
    BuildContext context, {
    required String caseId,
    required String turnId,
  }) => calls.add('plan:$caseId:$turnId');

  @override
  void openComplaint(BuildContext context, ComplaintTarget target) =>
      calls.add('complaint:${target.templateId}:${target.step?.number}');

  @override
  void openSituation(
    BuildContext context, {
    required String caseId,
    required String caseTitle,
  }) => calls.add('situation:$caseId');

  @override
  void openIntake(BuildContext context) => calls.add('intake');

  @override
  void openLogin(BuildContext context) => calls.add('login');

  @override
  void openProfile(BuildContext context) => calls.add('profile');
}

/// Роутер S3-регистратор.
class FakeCaseHubRouter implements CaseHubRouter {
  final List<String> calls = <String>[];

  @override
  void openPlan(
    BuildContext context, {
    required String caseId,
    required String turnId,
  }) => calls.add('plan:$caseId:$turnId');

  @override
  void openSituation(
    BuildContext context, {
    required String caseId,
    required String caseTitle,
    EnforcementStatus? enforcementStatus,
  }) => calls.add(
    enforcementStatus == null
        ? 'situation:$caseId'
        : 'situation:$caseId:${enforcementStatus.name}',
  );

  @override
  void openTurn(
    BuildContext context, {
    required String caseId,
    required String turnId,
  }) => calls.add('turn:$caseId:$turnId');

  @override
  void openIntake(BuildContext context) => calls.add('intake');

  @override
  void openSubmissions(
    BuildContext context, {
    required String caseTitle,
    String? turnId,
  }) => calls.add('submissions:$turnId');

  @override
  void openHistory(BuildContext context, {required String caseTitle}) =>
      calls.add('history:$caseTitle');

  @override
  void back(BuildContext context) => calls.add('back');

  @override
  void toCases(BuildContext context) => calls.add('cases');
}

class CasesTestDiModule extends CasesDiModule {
  const CasesTestDiModule(
    this.load,
    this.startNew,
    this.resolve, {
    required this.setArchived,
    required this.rename,
    required this.removals,
    required this.prefs,
  });

  final MockLoadCases load;
  final MockStartNewCase startNew;
  final MockResolveComplaint resolve;
  final MockSetArchived setArchived;
  final MockRenameCase rename;
  final FakeRemovalQueue removals;
  final FakeCasesPrefs prefs;

  @override
  void initModule(GetIt getIt) => getIt
    ..registerFactory(
      () => CasesBloc(
        load: load,
        startNew: startNew,
        resolveComplaint: resolve,
        setArchived: setArchived,
        removals: removals,
        prefs: prefs,
      ),
    )
    ..registerFactoryParam<RenameCaseBloc, CaseSummary, void>(
      (summary, _) => RenameCaseBloc(
        caseId: summary.id,
        rename: rename,
        title: summary.displayTitle,
        hasCustomTitle: summary.customTitle != null,
      ),
    );
}

class CaseHubTestDiModule extends CaseHubDiModule {
  const CaseHubTestDiModule(
    this.load, {
    required this.setArchived,
    required this.rename,
    required this.removals,
  });

  final MockLoadCaseHub load;
  final MockSetArchived setArchived;
  final MockRenameCase rename;
  final FakeRemovalQueue removals;

  @override
  void initModule(GetIt getIt) => getIt
    ..registerFactoryParam<CaseHubBloc, String, void>(
      (caseId, _) => CaseHubBloc(
        caseId: caseId,
        load: load,
        setArchived: setArchived,
        removals: removals,
      ),
    )
    ..registerFactoryParam<RenameCaseBloc, CaseSummary, void>(
      (summary, _) => RenameCaseBloc(
        caseId: summary.id,
        rename: rename,
        title: summary.displayTitle,
        hasCustomTitle: summary.customTitle != null,
      ),
    );
}

/// Обвязка виджет-тестов S2 и S3. Один экземпляр на тест.
class CasesHarness {
  CasesHarness._();

  static Future<CasesHarness> setUp() async {
    await GetIt.instance.reset();
    BaseDiModule.resetLaunchedScopes();
    registerFallbackValue(const EmptyUseCaseParams());
    await AppDateFormat.ensureInitialized();

    return CasesHarness._();
  }

  final MockLoadCases load = MockLoadCases();
  final MockStartNewCase startNew = MockStartNewCase();
  final MockResolveComplaint resolve = MockResolveComplaint();
  final MockLoadCaseHub loadHub = MockLoadCaseHub();
  final MockSetArchived setArchived = MockSetArchived();
  final MockRenameCase rename = MockRenameCase();
  final FakeRemovalQueue removals = FakeRemovalQueue();
  final FakeCasesPrefs prefs = FakeCasesPrefs();
  final FakeCasesRouter router = FakeCasesRouter();
  final FakeCaseHubRouter hubRouter = FakeCaseHubRouter();

  Future<void> pumpCases(WidgetTester tester, {bool settle = true}) => _pump(
    tester,
    CasesScreen(
      router: router,
      module: CasesTestDiModule(
        load,
        startNew,
        resolve,
        setArchived: setArchived,
        rename: rename,
        removals: removals,
        prefs: prefs,
      ),
    ),
    settle: settle,
  );

  /// [size] — экран устройства; по умолчанию выше макета, чтобы S3 целиком
  /// помещалась без прокрутки.
  Future<void> pumpHub(
    WidgetTester tester, {
    bool settle = true,
    Size size = _tall,
  }) => _pump(
    tester,
    CaseHubScreen(
      caseId: 'case-1',
      router: hubRouter,
      module: CaseHubTestDiModule(
        loadHub,
        setArchived: setArchived,
        rename: rename,
        removals: removals,
      ),
    ),
    settle: settle,
    size: size,
  );

  static const Size _tall = Size(402, 1400);

  Future<void> _pump(
    WidgetTester tester,
    Widget home, {
    required bool settle,
    Size size = _tall,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
    const padding = EdgeInsets.only(top: 58, bottom: 34);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AlgTheme.light(),
        locale: const Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, navigator) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: padding,
            viewPadding: padding,
            disableAnimations: true,
          ),
          child: navigator ?? const SizedBox.shrink(),
        ),
        home: home,
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }
}
