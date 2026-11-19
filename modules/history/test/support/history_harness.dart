import 'package:common_base/di.dart';
import 'package:common_base/localization.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:history/di/case_history_di_module.dart';
import 'package:history/domain/entities/case_history_target.dart';
import 'package:history/domain/entities/history_document_place.dart';
import 'package:history/domain/usecases/load_case_history_use_case.dart';
import 'package:history/domain/usecases/load_current_plan_turn_use_case.dart';
import 'package:history/domain/usecases/resolve_history_document_use_case.dart';
import 'package:history/presentation/bloc/case_history_bloc.dart';
import 'package:history/presentation/case_history_screen.dart';
import 'package:history/router/case_history_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ui_kit/ui_kit.dart';

import 'history_fixture.dart';

class MockLoadCaseHistory extends Mock implements LoadCaseHistoryUseCase {}

class MockResolveHistoryDocument extends Mock
    implements ResolveHistoryDocumentUseCase {}

class MockLoadCurrentPlanTurn extends Mock
    implements LoadCurrentPlanTurnUseCase {}

/// Роутер-регистратор S10.
class FakeCaseHistoryRouter implements CaseHistoryRouter {
  final List<String> calls = <String>[];

  @override
  void openPlanVersion(
    BuildContext context, {
    required int version,
    String? currentTurnId,
  }) => calls.add('version:$version:$currentTurnId');

  @override
  void openCurrentPlan(BuildContext context, {required String turnId}) =>
      calls.add('current:$turnId');

  @override
  void openSubmissions(
    BuildContext context, {
    required String caseTitle,
    String? turnId,
  }) => calls.add('submissions:$caseTitle:$turnId');

  @override
  void openDocument(
    BuildContext context, {
    required String templateId,
    required HistoryDocumentPlace place,
  }) => calls.add('document:$templateId:${place.runtimeType}:${place.turnId}');

  @override
  void back(BuildContext context) => calls.add('back');

  @override
  void toCases(BuildContext context) => calls.add('cases');
}

/// DI экрана для тестов: use case'ы — моки, блок настоящий.
class CaseHistoryTestDiModule extends CaseHistoryDiModule {
  const CaseHistoryTestDiModule(
    this.load, {
    required this.resolveDocument,
    required this.loadCurrentPlanTurn,
  });

  final MockLoadCaseHistory load;
  final MockResolveHistoryDocument resolveDocument;
  final MockLoadCurrentPlanTurn loadCurrentPlanTurn;

  @override
  void initModule(GetIt getIt) =>
      getIt.registerFactoryParam<CaseHistoryBloc, CaseHistoryTarget, void>(
        (target, _) => CaseHistoryBloc(
          target: target,
          load: load,
          resolveDocument: resolveDocument,
          loadCurrentPlanTurn: loadCurrentPlanTurn,
        ),
      );
}

/// Всё, что нужно виджет-тесту S10. Один экземпляр на тест.
class HistoryHarness {
  HistoryHarness._();

  static Future<HistoryHarness> setUp() async {
    await GetIt.instance.reset();
    BaseDiModule.resetLaunchedScopes();
    registerFallbackValue(
      const LoadCaseHistoryParams(caseId: HistoryFixture.caseId),
    );
    registerFallbackValue(
      const ResolveHistoryDocumentParams(
        caseId: HistoryFixture.caseId,
        templateId: '',
      ),
    );
    await AppDateFormat.ensureInitialized();

    return HistoryHarness._();
  }

  static const target = CaseHistoryTarget(
    caseId: HistoryFixture.caseId,
    caseTitle: HistoryFixture.caseTitle,
  );

  final MockLoadCaseHistory load = MockLoadCaseHistory();
  final MockResolveHistoryDocument resolveDocument =
      MockResolveHistoryDocument();
  final MockLoadCurrentPlanTurn loadCurrentPlanTurn = MockLoadCurrentPlanTurn();
  final FakeCaseHistoryRouter router = FakeCaseHistoryRouter();
  late final CaseHistoryTestDiModule module = CaseHistoryTestDiModule(
    load,
    resolveDocument: resolveDocument,
    loadCurrentPlanTurn: loadCurrentPlanTurn,
  );

  /// Первая страница — [first], по курсору `page2` — [second].
  void whenPages(CaseHistoryChunk first, {CaseHistoryChunk? second}) =>
      when(() => load(any())).thenAnswer((invocation) async {
        final params =
            invocation.positionalArguments.single as LoadCaseHistoryParams;

        return Result.success(
          params.cursor == null || second == null ? first : second,
        );
      });

  void whenFailure(AppFailure failure) =>
      when(() => load(any())).thenAnswer((_) async => Result.failure(failure));

  Future<void> pump(
    WidgetTester tester, {
    Size surfaceSize = const Size(402, 874),
    double textScale = 1,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = surfaceSize;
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
            textScaler: TextScaler.linear(textScale),
            disableAnimations: true,
          ),
          child: navigator ?? const SizedBox.shrink(),
        ),
        home: CaseHistoryScreen(target: target, router: router, module: module),
      ),
    );
    await tester.pumpAndSettle();
  }
}

/// Параметры загрузки для сравнения в моках.
abstract final class HistoryHarnessParams {
  static const firstPage = LoadCaseHistoryParams(caseId: HistoryFixture.caseId);
}
