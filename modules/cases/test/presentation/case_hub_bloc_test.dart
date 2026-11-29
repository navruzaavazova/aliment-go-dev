import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/case_hub_data.dart';
import 'package:cases/domain/fact_sections.dart';
import 'package:cases/presentation/hub/bloc/case_hub_bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../support/cases_harness.dart';
import '../support/hub_fixture.dart';

void main() {
  late MockLoadCaseHub load;

  setUp(() => load = MockLoadCaseHub());

  void stub(Result<AppFailure, CaseHubData> result) =>
      when(() => load(any())).thenAnswer((_) async => result);

  List<CaseHubCommand> record(CaseHubBloc bloc) {
    final commands = <CaseHubCommand>[];
    bloc.uiCommandsStream.listen(commands.add);

    return commands;
  }

  Future<CaseHubBloc> opened(CaseHubData data) async {
    stub(Result.success(data));
    final bloc = CaseHubBloc(
      caseId: 'case-1',
      load: load,
      setArchived: MockSetArchived(),
      removals: FakeRemovalQueue(),
    )..add(const CaseHubRequested());
    await pumpEventQueue();

    return bloc;
  }

  group('загрузка', () {
    test('данные — ready', () async {
      final bloc = await opened(hubData());

      expect(bloc.state.phase, CaseHubPhase.ready);
    });

    test('ошибки по видам', () async {
      const expected = <(AppFailure, CaseHubError)>[
        (CaseNotFoundFailure(), CaseHubError.notFound),
        (NoConnectionFailure(), CaseHubError.offline),
        (NetworkInfraFailure(statusCode: 500), CaseHubError.server),
      ];

      for (final (key, value) in expected) {
        stub(Result.failure(key));
        final bloc = CaseHubBloc(
          caseId: 'case-1',
          load: load,
          setArchived: MockSetArchived(),
          removals: FakeRemovalQueue(),
        )..add(const CaseHubRequested());
        await pumpEventQueue();

        expect(bloc.state.error, value, reason: '$key');
        await bloc.close();
      }
    });

    test(
      'возврат: перечитать всё; сеть пропала — показанное остаётся',
      () async {
        final bloc = await opened(hubData());
        stub(Result.failure(const NoConnectionFailure()));

        bloc.add(const CaseHubRefreshed());
        await pumpEventQueue();

        verify(load.forget).called(1);
        expect(bloc.state.phase, CaseHubPhase.ready);
      },
    );

    test('«Повторить» после ошибки — ошибка сброшена', () async {
      stub(Result.failure(const NoConnectionFailure()));
      final bloc = CaseHubBloc(
        caseId: 'case-1',
        load: load,
        setArchived: MockSetArchived(),
        removals: FakeRemovalQueue(),
      )..add(const CaseHubRequested());
      await pumpEventQueue();
      expect(bloc.state.error, CaseHubError.offline);

      stub(Result.success(hubData()));
      bloc.add(const CaseHubRequested());
      await pumpEventQueue();

      expect(bloc.state.phase, CaseHubPhase.ready);
      expect(bloc.state.error, isNull);
    });

    test('«Повторить» и возврат одной очередью — второй ждёт первый', () async {
      final first = Completer<Result<AppFailure, CaseHubData>>();
      var calls = 0;
      when(() => load(any())).thenAnswer((_) {
        calls++;

        return calls == 1
            ? first.future
            : Future.value(Result.success(hubData()));
      });
      final bloc =
          CaseHubBloc(
              caseId: 'case-1',
              load: load,
              setArchived: MockSetArchived(),
              removals: FakeRemovalQueue(),
            )
            ..add(const CaseHubRequested())
            ..add(const CaseHubRefreshed());
      addTearDown(bloc.close);
      await pumpEventQueue();

      verifyNever(load.forget);
      first.complete(Result.success(hubData()));
      await pumpEventQueue();

      verify(load.forget).called(1);
      expect(calls, 2);
    });

    test('возврат: дела нет — «Дело не найдено»', () async {
      final bloc = await opened(hubData());
      stub(Result.failure(const CaseNotFoundFailure()));

      bloc.add(const CaseHubRefreshed());
      await pumpEventQueue();

      expect(bloc.state.error, CaseHubError.notFound);
    });
  });

  test('факты раскрываются и сворачиваются', () async {
    final bloc = await opened(hubData());

    bloc.add(const CaseHubFactToggled(FactSectionKind.enforcement));
    await pumpEventQueue();
    expect(bloc.state.expanded, {FactSectionKind.enforcement});

    bloc.add(const CaseHubFactToggled(FactSectionKind.enforcement));
    await pumpEventQueue();
    expect(bloc.state.expanded, isEmpty);
  });

  group('«Факты дела» целиком (AG-0051, D85)', () {
    test('по умолчанию: есть план — свёрнуты, плана нет — раскрыты', () async {
      final expected = <(CaseHubData, bool)>[
        (hubData(), false),
        (hubData(kind: CaseHubKind.stale), false),
        (hubData(kind: CaseHubKind.draft), true),
        (hubData(kind: CaseHubKind.draft, activeTurnId: 'turn-busy'), true),
        (hubData(kind: CaseHubKind.stop, stopTurnId: 'stop'), true),
      ];

      for (final (data, isExpanded) in expected) {
        final bloc = await opened(data);

        expect(bloc.state.factsExpanded, isNull, reason: '${data.kind}');
        expect(
          bloc.state.isFactsExpanded(data),
          isExpanded,
          reason: '${data.kind}',
        );
        await bloc.close();
      }
    });

    test('заголовок переключает', () async {
      final data = hubData();
      final bloc = await opened(data);

      bloc.add(const CaseHubFactsToggled());
      await pumpEventQueue();
      expect(bloc.state.isFactsExpanded(data), isTrue);

      bloc.add(const CaseHubFactsToggled());
      await pumpEventQueue();
      expect(bloc.state.isFactsExpanded(data), isFalse);
    });

    test('выбор переживает тихое перечитывание, секции — тоже', () async {
      final bloc = await opened(hubData());
      bloc
        ..add(const CaseHubFactsToggled())
        ..add(const CaseHubFactToggled(FactSectionKind.enforcement));
      await pumpEventQueue();

      bloc.add(const CaseHubRefreshed());
      await pumpEventQueue();

      expect(bloc.state.factsExpanded, isTrue);
      expect(bloc.state.isFactsExpanded(bloc.state.data!), isTrue);
      expect(bloc.state.expanded, {FactSectionKind.enforcement});
    });

    test('план появился при перечитывании — без выбора свернулись', () async {
      final bloc = await opened(hubData(kind: CaseHubKind.draft));
      expect(bloc.state.isFactsExpanded(bloc.state.data!), isTrue);
      stub(Result.success(hubData()));

      bloc.add(const CaseHubRefreshed());
      await pumpEventQueue();

      expect(bloc.state.isFactsExpanded(bloc.state.data!), isFalse);
    });

    test('дела ещё нет — заголовок ничего не меняет', () async {
      stub(Result.failure(const NoConnectionFailure()));
      final bloc = CaseHubBloc(
        caseId: 'case-1',
        load: load,
        setArchived: MockSetArchived(),
        removals: FakeRemovalQueue(),
      )..add(const CaseHubRequested());
      await pumpEventQueue();

      bloc.add(const CaseHubFactsToggled());
      await pumpEventQueue();

      expect(bloc.state.factsExpanded, isNull);
    });
  });

  group('главное действие', () {
    test('план — S5 дела (D72: без прошлого текста)', () async {
      final bloc = await opened(hubData());
      final commands = record(bloc);

      bloc.add(const CaseHubMainActionTapped());
      await pumpEventQueue();

      final command = commands.single as CaseHubOpenSituationCommand;
      expect(command.caseTitle, hubData().title);
    });

    test('идёт разбор — S6 этого хода, нового не запускаем', () async {
      final bloc = await opened(hubData(activeTurnId: 'turn-busy'));
      final commands = record(bloc);

      bloc.add(const CaseHubMainActionTapped());
      await pumpEventQueue();

      expect((commands.single as CaseHubOpenTurnCommand).turnId, 'turn-busy');
    });

    test('stop — S8 хода стопа', () async {
      final bloc = await opened(
        hubData(kind: CaseHubKind.stop, stopTurnId: 'stop'),
      );
      final commands = record(bloc);

      bloc.add(const CaseHubMainActionTapped());
      await pumpEventQueue();

      expect((commands.single as CaseHubOpenPlanCommand).turnId, 'stop');
    });
  });

  test('«Открыть план» — S8 хода плана', () async {
    final bloc = await opened(hubData());
    final commands = record(bloc);

    bloc.add(const CaseHubPlanTapped());
    await pumpEventQueue();

    expect((commands.single as CaseHubOpenPlanCommand).turnId, 'turn-1');
  });

  test('«Заполнить» — только у дела из анкеты на устройстве', () async {
    final foreign = await opened(hubData(kind: CaseHubKind.draft));
    final foreignCommands = record(foreign);
    foreign.add(const CaseHubFillTapped());
    await pumpEventQueue();
    expect(foreignCommands, isEmpty);

    final own = await opened(
      hubData(kind: CaseHubKind.draft, canFillIntake: true),
    );
    final ownCommands = record(own);
    own.add(const CaseHubFillTapped());
    await pumpEventQueue();
    expect(ownCommands.single, isA<CaseHubOpenIntakeCommand>());
  });
}
