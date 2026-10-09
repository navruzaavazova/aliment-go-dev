import 'package:common_base/di.dart';
import 'package:common_base/localization.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:submissions/di/my_submissions_di_module.dart';
import 'package:submissions/domain/entities/exit_step.dart';
import 'package:submissions/domain/entities/my_submissions_data.dart';
import 'package:submissions/domain/entities/submission_edit_request.dart';
import 'package:submissions/domain/entities/submissions_form_outcome.dart';
import 'package:submissions/domain/entities/submissions_target.dart';
import 'package:submissions/domain/usecases/load_my_submissions_use_case.dart';
import 'package:submissions/presentation/bloc/my_submissions_bloc.dart';
import 'package:submissions/presentation/my_submissions_screen.dart';
import 'package:submissions/router/my_submissions_router.dart';
import 'package:ui_kit/ui_kit.dart';

import 'submissions_fixture.dart';

class MockLoadMySubmissions extends Mock implements LoadMySubmissionsUseCase {}

/// Роутер-регистратор: запоминает выходы, итоги отдаёт заданные.
class FakeMySubmissionsRouter implements MySubmissionsRouter {
  final List<(String, ExitStep?)> exits = <(String, ExitStep?)>[];
  final List<SubmissionEditRequest> edits = <SubmissionEditRequest>[];
  final List<String> marks = <String>[];
  final List<bool> backs = <bool>[];
  int casesCalls = 0;

  bool exitChanged = false;
  SubmissionsFormOutcome? nextOutcome;

  @override
  Future<bool> openExit(
    BuildContext context, {
    required String caseId,
    required String templateId,
    ExitStep? step,
  }) async {
    exits.add((templateId, step));

    return exitChanged;
  }

  @override
  Future<SubmissionsFormOutcome?> addSubmission(
    BuildContext context, {
    required String caseId,
  }) async {
    marks.add(caseId);

    return nextOutcome;
  }

  @override
  Future<SubmissionsFormOutcome?> editSubmission(
    BuildContext context,
    SubmissionEditRequest request,
  ) async {
    edits.add(request);

    return nextOutcome;
  }

  @override
  void back(BuildContext context, {required bool changed}) =>
      backs.add(changed);

  @override
  void toCases(BuildContext context) => casesCalls++;
}

/// DI экрана для тестов: загрузка — мок, блок настоящий.
class MySubmissionsTestDiModule extends MySubmissionsDiModule {
  const MySubmissionsTestDiModule(this.load);

  final MockLoadMySubmissions load;

  @override
  void initModule(GetIt getIt) =>
      getIt.registerFactoryParam<MySubmissionsBloc, SubmissionsTarget, void>(
        (target, _) => MySubmissionsBloc(target: target, load: load),
      );
}

/// Всё, что нужно виджет-тесту «Мои подачи». Один экземпляр на тест.
class SubmissionsHarness {
  SubmissionsHarness._();

  static Future<SubmissionsHarness> setUp() async {
    await GetIt.instance.reset();
    BaseDiModule.resetLaunchedScopes();
    registerFallbackValue(const LoadMySubmissionsParams(target));
    await AppDateFormat.ensureInitialized();

    return SubmissionsHarness._();
  }

  static const target = SubmissionsTarget(
    caseId: SubmissionsFixture.caseId,
    caseTitle: SubmissionsFixture.caseTitle,
    turnId: SubmissionsFixture.turnId,
  );

  final MockLoadMySubmissions load = MockLoadMySubmissions();
  final FakeMySubmissionsRouter router = FakeMySubmissionsRouter();
  late final MySubmissionsTestDiModule module = MySubmissionsTestDiModule(load);

  void whenData(MySubmissionsData data) =>
      when(() => load(any())).thenAnswer((_) async => Result.success(data));

  void whenFailure(AppFailure failure) =>
      when(() => load(any())).thenAnswer((_) async => Result.failure(failure));

  Future<void> pump(
    WidgetTester tester, {
    Size surfaceSize = const Size(402, 874),
    double textScale = 1,
    bool settle = true,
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
        home: MySubmissionsScreen(
          target: target,
          router: router,
          module: module,
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }
}
