import 'package:alimony_core/alimony_core.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:plan/domain/entities/plan_outcome.dart';
import 'package:plan/domain/entities/plan_target.dart';
import 'package:plan/domain/plan_grouping.dart';
import 'package:plan/domain/usecases/load_plan_use_case.dart';
import 'package:plan/presentation/bloc/plan_bloc.dart';

import '../support/plan_fixture.dart';

class _MockLoadPlan extends Mock implements LoadPlanUseCase {}

class _MockLogger extends Mock implements Logger {}

void main() {
  late _MockLoadPlan loadPlan;
  late _MockLogger logger;

  const target = PlanTarget(
    caseId: PlanFixture.caseId,
    turnId: PlanFixture.turnId,
  );
  final data = PlanGrouping.build(
    plan: PlanFixture.withDocuments(),
    caseTitle: PlanFixture.caseTitle,
    facts: PlanFixture.caseEntity().facts,
    catalog: PlanFixture.catalog,
    resolver: DeadlineResolver(WorkingDayCalendar.ru()),
    today: PlanFixture.today,
  );
  const stop = PlanStopped(
    reason: StopReason.abroad,
    caseTitle: PlanFixture.caseTitle,
    situationText: PlanFixture.situationText,
  );

  setUpAll(() => registerFallbackValue(target));

  setUp(() {
    loadPlan = _MockLoadPlan();
    logger = _MockLogger();
  });

  PlanBloc build() =>
      PlanBloc(target: target, loadPlan: loadPlan, logger: logger);

  void whenLoad(Result<AppFailure, PlanOutcome> result) =>
      when(() => loadPlan(any())).thenAnswer((_) async => result);

  blocTest<PlanBloc, PlanState>(
    'ready — план',
    setUp: () => whenLoad(Result.success(PlanReady(data))),
    build: build,
    act: (bloc) => bloc.add(const PlanRequested()),
    expect: () => [
      const PlanState(target: target),
      PlanState(target: target, phase: PlanScreenPhase.plan, data: data),
    ],
  );

  blocTest<PlanBloc, PlanState>(
    'stop — S8-stop',
    setUp: () => whenLoad(const Result.success(stop)),
    build: build,
    act: (bloc) => bloc.add(const PlanRequested()),
    // Первое — загрузка.
    skip: 1,
    expect: () => [
      const PlanState(target: target, phase: PlanScreenPhase.stop, stop: stop),
    ],
  );

  test('ход без плана и стопа — к делу', () async {
    whenLoad(const Result.success(PlanNotAvailable()));
    final bloc = build();
    final commands = bloc.uiCommandsStream.toList();

    bloc.add(const PlanRequested());
    await Future<void>.delayed(Duration.zero);
    await bloc.close();

    expect(await commands, [isA<PlanOpenCaseCommand>()]);
  });

  blocTest<PlanBloc, PlanState>(
    'нет сети — ошибка с повтором',
    setUp: () => whenLoad(const Result.failure(NoConnectionFailure())),
    build: build,
    act: (bloc) => bloc.add(const PlanRequested()),
    // Первое — загрузка.
    skip: 1,
    expect: () => [
      const PlanState(target: target, phase: PlanScreenPhase.error),
    ],
  );

  for (final failure in <AppFailure>[
    const TurnNotFoundFailure(),
    const CaseNotFoundFailure(),
  ]) {
    blocTest<PlanBloc, PlanState>(
      '${failure.runtimeType} — ошибка без повтора',
      setUp: () => whenLoad(Result.failure(failure)),
      build: build,
      act: (bloc) => bloc.add(const PlanRequested()),
      skip: 1,
      expect: () => [
        const PlanState(
          target: target,
          phase: PlanScreenPhase.error,
          canRetry: false,
        ),
      ],
    );
  }

  for (final failure in <AppFailure>[
    const UnauthorizedFailure(statusCode: 401),
    const RequestCancelledFailure(),
  ]) {
    blocTest<PlanBloc, PlanState>(
      '${failure.runtimeType} — экран остаётся на скелете, ничего нового',
      setUp: () => whenLoad(Result.failure(failure)),
      build: build,
      act: (bloc) => bloc.add(const PlanRequested()),
      expect: () => [const PlanState(target: target)],
    );
  }

  test('«Изменить ответ» — S5 с названием дела и прошлым текстом', () async {
    whenLoad(const Result.success(stop));
    final bloc = build();
    final commands = bloc.uiCommandsStream.toList();

    bloc.add(const PlanRequested());
    await Future<void>.delayed(Duration.zero);
    bloc.add(const PlanEditAnswerTapped());
    await Future<void>.delayed(Duration.zero);
    await bloc.close();

    final command = (await commands).single as PlanEditSituationCommand;
    expect(command.caseTitle, PlanFixture.caseTitle);
    expect(command.previousText, PlanFixture.situationText);
  });

  test('документ, юрист, назад — команды роутеру', () async {
    final bloc = build();
    final commands = bloc.uiCommandsStream.toList();

    bloc
      ..add(const PlanDocumentTapped('req_ip_status_info'))
      ..add(const PlanFindLawyerTapped())
      ..add(const PlanBackTapped());
    await Future<void>.delayed(Duration.zero);
    await bloc.close();

    expect(await commands, [
      isA<PlanOpenDocumentCommand>().having(
        (command) => command.templateId,
        'templateId',
        'req_ip_status_info',
      ),
      isA<PlanFindLawyerCommand>(),
      isA<PlanOpenCaseCommand>(),
    ]);
  });

  test('заглушка — только запись в лог', () async {
    final bloc = build();
    final commands = bloc.uiCommandsStream.toList();

    bloc.add(const PlanStubTapped(PlanStubAction.downloadAll));
    await Future<void>.delayed(Duration.zero);
    await bloc.close();

    expect(await commands, isEmpty);
    verify(() => logger.info(any(that: contains('AG-0016')))).called(1);
  });
}
