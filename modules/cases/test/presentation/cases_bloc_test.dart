import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:cases/domain/cases_builder.dart';
import 'package:cases/domain/entities/case_list_item.dart';
import 'package:cases/domain/entities/cases_overview.dart';
import 'package:cases/domain/entities/complaint_target.dart';
import 'package:cases/domain/entities/now_item.dart';
import 'package:cases/domain/entities/now_kind.dart';
import 'package:cases/domain/usecases/resolve_complaint_use_case.dart';
import 'package:cases/presentation/cases/bloc/cases_bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../support/cases_fixture.dart';
import '../support/cases_harness.dart';

void main() {
  late MockLoadCases load;
  late MockStartNewCase startNew;
  late MockResolveComplaint resolve;

  CasesOverview overview(List<CaseSummary> cases, {bool isGuest = false}) =>
      CasesBuilder.build(
        cases: cases,
        draft: null,
        lastOpened: const {},
        isGuest: isGuest,
      );

  setUpAll(() {
    registerFallbackValue(const EmptyUseCaseParams());
    registerFallbackValue(
      const NowComplaint(caseId: 'c', templateId: 't', inPlan: false),
    );
  });

  setUp(() {
    load = MockLoadCases();
    startNew = MockStartNewCase();
    resolve = MockResolveComplaint();
  });

  void stubLoad(Result<AppFailure, CasesOverview> result) =>
      when(() => load(any())).thenAnswer((_) async => result);

  CasesBloc build() =>
      CasesBloc(load: load, startNew: startNew, resolveComplaint: resolve);

  List<CasesCommand> record(CasesBloc bloc) {
    final commands = <CasesCommand>[];
    bloc.uiCommandsStream.listen(commands.add);

    return commands;
  }

  Future<CasesBloc> opened(CasesOverview shown) async {
    stubLoad(Result.success(shown));
    final bloc = build()..add(const CasesRequested());
    await pumpEventQueue();

    return bloc;
  }

  group('загрузка', () {
    test('список', () async {
      final bloc = await opened(overview([summary('a')]));

      expect(bloc.state.phase, CasesPhase.list);
      expect(bloc.state.overview?.cases, hasLength(1));
    });

    test('пусто', () async {
      final bloc = await opened(overview(const []));

      expect(bloc.state.phase, CasesPhase.empty);
    });

    test('нет сети и 5xx — «Нет связи»', () async {
      for (final failure in <AppFailure>[
        const NoConnectionFailure(),
        const NetworkInfraFailure(statusCode: 500),
      ]) {
        stubLoad(Result.failure(failure));
        final bloc = build()..add(const CasesRequested());
        await pumpEventQueue();

        expect(bloc.state.phase, CasesPhase.offline, reason: '$failure');
        await bloc.close();
      }
    });

    test('401 — состояние не меняется: сессию разбирает обработчик', () async {
      stubLoad(Result.failure(const UnauthorizedFailure(statusCode: 401)));
      final bloc = build()..add(const CasesRequested());
      await pumpEventQueue();

      expect(bloc.state.phase, CasesPhase.loading);
    });

    test('тихий перезапрос: ошибка не прячет список', () async {
      final bloc = await opened(overview([summary('a')]));
      stubLoad(Result.failure(const NoConnectionFailure()));

      bloc.add(const CasesRefreshed());
      await pumpEventQueue();

      expect(bloc.state.phase, CasesPhase.list);
    });

    test('тихий перезапрос после «Нет связи» — показывает список', () async {
      stubLoad(Result.failure(const NoConnectionFailure()));
      final bloc = build()..add(const CasesRequested());
      await pumpEventQueue();
      stubLoad(Result.success(overview([summary('a')])));

      bloc.add(const CasesRefreshed());
      await pumpEventQueue();

      expect(bloc.state.phase, CasesPhase.list);
    });
  });

  group('«Сейчас»', () {
    Future<List<CasesCommand>> tap(NowItem item) async {
      final bloc = await opened(overview([summary('a')]));
      final commands = record(bloc);
      bloc.add(CasesNowActionTapped(item));
      await pumpEventQueue();

      return commands;
    }

    test('нужны данные — S8 хода плана', () async {
      final commands = await tap(
        const NowItem(
          kind: NowKind.missingData,
          caseId: 'a',
          action: NextAction(kind: NextActionKind.missingData, turnId: 't1'),
        ),
      );

      expect(commands.single, isA<CasesOpenPlanCommand>());
      expect((commands.single as CasesOpenPlanCommand).turnId, 't1');
    });

    test('stop — S8 хода стопа', () async {
      final commands = await tap(
        const NowItem(
          kind: NowKind.stop,
          caseId: 'a',
          action: NextAction(kind: NextActionKind.stop, turnId: 'stop'),
        ),
      );

      expect((commands.single as CasesOpenPlanCommand).turnId, 'stop');
    });

    test('без хода — S3 дела', () async {
      final commands = await tap(
        const NowItem(
          kind: NowKind.readyToSubmit,
          caseId: 'a',
          action: NextAction(kind: NextActionKind.readyToSubmit),
        ),
      );

      expect((commands.single as CasesOpenCaseCommand).caseId, 'a');
    });

    test('план устарел — S5', () async {
      final commands = await tap(
        const NowItem(kind: NowKind.planStale, caseId: 'a', caseTitle: 'А'),
      );

      expect(commands.single, isA<CasesOpenSituationCommand>());
    });

    test('анкета — анкета', () async {
      final commands = await tap(const NowItem(kind: NowKind.intakeUnfinished));

      expect(commands.single, isA<CasesOpenIntakeCommand>());
    });

    test('жалоба — цель от ResolveComplaintUseCase', () async {
      final target = ComplaintTarget(
        caseId: 'a',
        templateId: 'complaint_osp_head',
        step: ComplaintStep(
          number: 2,
          title: 'Шаг',
          planCreatedAt: DateTime.utc(2026, 9, 18),
        ),
      );
      when(() => resolve(any()))
          .thenAnswer((_) async => Result.success(target));

      final commands = await tap(
        const NowItem(
          kind: NowKind.responseOverdue,
          caseId: 'a',
          action: NextAction(
            kind: NextActionKind.responseOverdue,
            templateId: 'complaint_osp_head',
            inPlan: true,
          ),
        ),
      );

      expect((commands.single as CasesOpenComplaintCommand).target, target);
    });
  });

  test(
    'шит: карточка «Закончите анкету» у дела — S3, без дела — анкета',
    () async {
      final bloc = await opened(overview([summary('a')]));
      final commands = record(bloc);

      bloc
        ..add(
          const CasesNowCaseTapped(
            NowItem(kind: NowKind.intakeUnfinished, caseId: 'a'),
          ),
        )
        ..add(
          const CasesNowCaseTapped(NowItem(kind: NowKind.intakeUnfinished)),
        );
      await pumpEventQueue();

      expect((commands.first as CasesOpenCaseCommand).caseId, 'a');
      expect(commands.last, isA<CasesOpenIntakeCommand>());
    },
  );

  test('жалоба: пока дотягивается план, кнопка дела в загрузке', () async {
    final pending = Completer<Result<AppFailure, ComplaintTarget>>();
    when(() => resolve(any())).thenAnswer((_) => pending.future);
    final bloc = await opened(overview([summary('a')]));

    bloc.add(
      const CasesNowActionTapped(
        NowItem(
          kind: NowKind.appealRunning,
          caseId: 'a',
          action: NextAction(
            kind: NextActionKind.appealRunning,
            templateId: 'complaint_osp_head',
            inPlan: true,
          ),
        ),
      ),
    );
    await pumpEventQueue();
    expect(bloc.state.openingCaseId, 'a');

    pending.complete(
      const Result.success(
        ComplaintTarget(caseId: 'a', templateId: 'complaint_osp_head'),
      ),
    );
    await pumpEventQueue();
    expect(bloc.state.openingCaseId, isNull);
  });

  test('«Ещё N» — шит со всеми поводами', () async {
    final bloc = await opened(
      overview([
        summary('a', kind: NextActionKind.missingData),
        summary('b', kind: NextActionKind.planStale),
      ]),
    );
    final commands = record(bloc);

    bloc.add(const CasesMoreTapped());
    await pumpEventQueue();

    expect((commands.single as CasesShowSheetCommand).items, hasLength(2));
  });

  test('карточка дела — S3, анкета без дела — анкета', () async {
    final bloc = await opened(overview([summary('a')]));
    final commands = record(bloc);

    bloc
      ..add(CasesCaseTapped(CaseListItem(summary: summary('a'))))
      ..add(const CasesCaseTapped(CaseListItem.localDraft()));
    await pumpEventQueue();

    expect(commands.first, isA<CasesOpenCaseCommand>());
    expect(commands.last, isA<CasesOpenIntakeCommand>());
  });

  group('«Новое дело»', () {
    Future<List<CasesCommand>> tap(StartNewCaseResult outcome) async {
      when(() => startNew(any()))
          .thenAnswer((_) async => Result.success(outcome));
      final bloc = await opened(overview([summary('a')]));
      final commands = record(bloc);
      bloc.add(const CasesNewCaseTapped());
      await pumpEventQueue();

      expect(bloc.state.isStarting, isFalse);

      return commands;
    }

    test('чистая или продолжение — анкета', () async {
      expect(
        (await tap(const StartNewFresh())).single,
        isA<CasesOpenIntakeCommand>(),
      );
      expect(
        (await tap(const StartNewContinue())).single,
        isA<CasesOpenIntakeCommand>(),
      );
    });

    test('без сети — тост «Нет сети», анкета не открывается', () async {
      final commands = await tap(
        const StartNewFailed(StartNewFailure.noConnection),
      );

      expect(
        (commands.single as CasesToastCommand).toast,
        CasesToast.noConnection,
      );
    });

    test('гость с законченной анкетой — вход', () async {
      final commands = await tap(const StartNewLoginRequired());

      expect(commands.single, isA<CasesOpenLoginCommand>());
    });

    test('сервер — свой тост', () async {
      final commands = await tap(const StartNewFailed(StartNewFailure.server));

      expect(
        (commands.single as CasesToastCommand).toast,
        CasesToast.startFailed,
      );
    });
  });
}
