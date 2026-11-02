import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:cases/domain/case_state_resolver.dart';
import 'package:cases/domain/cases_builder.dart';
import 'package:cases/domain/entities/case_action.dart';
import 'package:cases/domain/entities/case_list_item.dart';
import 'package:cases/domain/entities/cases_overview.dart';
import 'package:cases/domain/entities/complaint_target.dart';
import 'package:cases/domain/entities/now_item.dart';
import 'package:cases/domain/usecases/resolve_complaint_use_case.dart';
import 'package:cases/domain/usecases/set_case_archived_use_case.dart';
import 'package:cases/presentation/cases/bloc/cases_bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../support/cases_fixture.dart';
import '../support/cases_harness.dart';

const _draftStep = IntakeProgress(step: 3, total: 7);

void main() {
  final today = DateTime(2026, 10, 20);
  late MockLoadCases load;
  late MockStartNewCase startNew;
  late MockResolveComplaint resolve;
  late MockSetArchived setArchived;
  late FakeRemovalQueue removals;
  late FakeCasesPrefs prefs;

  CasesOverview staleOverview(
    List<CaseSummary> cases,
    CasesStaleReason reason,
  ) => CasesBuilder.build(
    cases: cases,
    draft: null,
    transferred: const <String>{},
    today: today,
    isGuest: false,
    staleReason: reason,
  );

  CasesOverview overview(List<CaseSummary> cases, {bool isGuest = false}) =>
      CasesBuilder.build(
        cases: cases,
        draft: null,
        transferred: const <String>{},
        today: today,
        isGuest: isGuest,
      );

  CaseListItem card(CaseSummary value, {LocalIntakeDraft? draft}) =>
      CaseListItem(
        summary: value,
        state: CaseStateResolver.resolve(value, draft: draft, today: today),
      );

  NowItem now(CaseSummary value) {
    final state = card(value).state;

    return NowItem(summary: value, kind: state.kind!, state: state);
  }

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
    setArchived = MockSetArchived();
    removals = FakeRemovalQueue();
    prefs = FakeCasesPrefs();
  });

  void stubLoad(Result<AppFailure, CasesOverview> result) =>
      when(() => load(any())).thenAnswer((_) async => result);

  CasesBloc build() => CasesBloc(
    load: load,
    startNew: startNew,
    resolveComplaint: resolve,
    setArchived: setArchived,
    removals: removals,
    prefs: prefs,
  );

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

    test('без кэша: нет сети — offline, 5xx — serverError (Д-104)', () async {
      for (final (failure, phase) in <(AppFailure, CasesPhase)>[
        (const NoConnectionFailure(), CasesPhase.offline),
        (const NetworkInfraFailure(statusCode: 500), CasesPhase.serverError),
      ]) {
        stubLoad(Result.failure(failure));
        final bloc = build()..add(const CasesRequested());
        await pumpEventQueue();

        expect(bloc.state.phase, phase, reason: '$failure');
        await bloc.close();
      }
    });

    test('список из кэша — тост с причиной', () async {
      stubLoad(
        Result.success(
          staleOverview([summary('a')], CasesStaleReason.serverError),
        ),
      );
      final bloc = build();
      final commands = record(bloc);

      bloc.add(const CasesRequested());
      await pumpEventQueue();

      expect(bloc.state.phase, CasesPhase.list);
      expect(
        commands.single,
        isA<CasesStaleToastCommand>().having(
          (c) => c.reason,
          'reason',
          CasesStaleReason.serverError,
        ),
      );
    });

    test(
      'возврат на S2 тост «из кэша» не повторяет, «Повторить» — да',
      () async {
        stubLoad(
          Result.success(
            staleOverview([summary('a')], CasesStaleReason.offline),
          ),
        );
        final bloc = await opened(
          staleOverview([summary('a')], CasesStaleReason.offline),
        );
        final commands = record(bloc);

        bloc.add(const CasesRefreshed(isUserInitiated: false));
        await pumpEventQueue();
        expect(commands, isEmpty);

        bloc.add(const CasesRefreshed());
        await pumpEventQueue();
        expect(commands.single, isA<CasesStaleToastCommand>());
      },
    );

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
        now(
          summary(
            'a',
            action: const NextAction(
              kind: NextActionKind.missingData,
              turnId: 't1',
            ),
          ),
        ),
      );

      expect(commands.single, isA<CasesOpenPlanCommand>());
      expect((commands.single as CasesOpenPlanCommand).turnId, 't1');
    });

    test('stop — S8 хода стопа', () async {
      final commands = await tap(
        now(
          summary(
            'a',
            action: const NextAction(kind: NextActionKind.stop, turnId: 'stop'),
          ),
        ),
      );

      expect((commands.single as CasesOpenPlanCommand).turnId, 'stop');
    });

    test('без хода — S3 дела', () async {
      final commands = await tap(
        now(summary('a', kind: NextActionKind.readyToSubmit)),
      );

      expect((commands.single as CasesOpenCaseCommand).caseId, 'a');
    });

    test('план устарел — S5', () async {
      final commands = await tap(
        now(summary('a', kind: NextActionKind.planStale)),
      );

      expect(
        (commands.single as CasesOpenSituationCommand).caseTitle,
        'Дело a',
      );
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
        now(
          summary(
            'a',
            action: const NextAction(
              kind: NextActionKind.responseOverdue,
              templateId: 'complaint_osp_head',
              inPlan: true,
            ),
          ),
        ),
      );

      expect((commands.single as CasesOpenComplaintCommand).target, target);
    });
  });

  test('шит: карточка вне кнопки — S3 дела', () async {
    final bloc = await opened(overview([summary('a')]));
    final commands = record(bloc);

    bloc.add(
      CasesNowCaseTapped(now(summary('a', kind: NextActionKind.missingData))),
    );
    await pumpEventQueue();

    expect((commands.single as CasesOpenCaseCommand).caseId, 'a');
  });

  test('жалоба: пока дотягивается план, кнопка дела в загрузке', () async {
    final pending = Completer<Result<AppFailure, ComplaintTarget>>();
    when(() => resolve(any())).thenAnswer((_) => pending.future);
    final bloc = await opened(overview([summary('a')]));

    bloc.add(CasesNowActionTapped(now(summary('a', action: appeal()))));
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

  group('карточка дела', () {
    Future<CasesCommand> tap(CaseListItem item) async {
      final bloc = await opened(overview([summary('a')]));
      final commands = record(bloc);
      bloc.add(CasesCaseTapped(item));
      await pumpEventQueue();

      return commands.single;
    }

    test('любое состояние — S3', () async {
      for (final value in [
        summary('a', kind: NextActionKind.responseOverdue),
        summary('a', kind: NextActionKind.missingData),
        summary('a', digest: digest(awaitingReply: 1)),
      ]) {
        expect((await tap(card(value)) as CasesOpenCaseCommand).caseId, 'a');
      }
    });

    test('идёт разбор — S6 хода (Д-93)', () async {
      final command = await tap(
        card(summary('a', activeTurnId: 'turn-2')),
      ) as CasesOpenTurnCommand;

      expect((command.caseId, command.turnId), ('a', 'turn-2'));
    });

    test('черновик с анкетой на устройстве — анкета', () async {
      final command = await tap(
        card(
          summary('a', status: CaseStatus.draft),
          draft: const LocalIntakeDraft(finished: false, caseId: 'a'),
        ),
      );

      expect(command, isA<CasesOpenIntakeCommand>());
    });

    test('черновик с другого устройства и «плана нет» — S3 (Д-98)', () async {
      expect(
        await tap(card(summary('a', status: CaseStatus.draft))),
        isA<CasesOpenCaseCommand>(),
      );
      expect(
        await tap(
          card(
            summary('a', status: CaseStatus.draft),
            draft: const LocalIntakeDraft(finished: true, caseId: 'a'),
          ),
        ),
        isA<CasesOpenCaseCommand>(),
      );
    });

    test('анкета без дела — анкета', () async {
      expect(
        await tap(
          CaseListItem.localDraft(const LocalIntakeDraft(finished: false)),
        ),
        isA<CasesOpenIntakeCommand>(),
      );
    });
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

  group('действия с делом (AG-0031)', () {
    setUpAll(
      () => registerFallbackValue(
        const SetCaseArchivedParams(caseId: 'c', isArchived: true),
      ),
    );

    test('долгое нажатие — шит по таблице SPEC §1', () async {
      final bloc = await opened(overview([summary('a')]));
      final commands = record(bloc);

      bloc.add(CasesActionsRequested(summary: summary('a')));
      await pumpEventQueue();

      final command = commands.single as CasesShowActionsCommand;
      expect(command.menu.items.map((item) => item.action), [
        CaseAction.rename,
        CaseAction.archive,
        CaseAction.delete,
      ]);
    });

    test('анкета без дела — «Удалить анкету», диалог с шагом', () async {
      final bloc = await opened(overview([summary('a')]));
      final commands = record(bloc);

      bloc
        ..add(const CasesActionsRequested(draftStep: _draftStep))
        ..add(
          const CasesActionChosen(
            CaseAction.deleteDraft,
            draftStep: _draftStep,
          ),
        );
      await pumpEventQueue();

      expect(
        (commands.first as CasesShowActionsCommand).menu.items.single.action,
        CaseAction.deleteDraft,
      );
      final confirm = commands.last as CasesConfirmDeleteCommand;
      expect(confirm.removal, const DraftDeletion());
      expect(confirm.details.draftStep, _draftStep);
    });

    test('удаление: карточка скрыта, тост; «Отменить» — на месте', () async {
      final bloc = await opened(overview([summary('a'), summary('b')]));
      final commands = record(bloc);

      bloc.add(const CasesDeleteConfirmed(CaseDeletion('a')));
      await pumpEventQueue();

      expect(bloc.state.visible?.cases.map((item) => item.summary?.id), ['b']);
      expect(commands.single, isA<CasesRemovalToastCommand>());

      bloc.add(const CasesRemovalUndone(CaseDeletion('a')));
      await pumpEventQueue();

      expect(bloc.state.visible?.cases, hasLength(2));
      expect(removals.sent, isEmpty);
    });

    test('тост закрылся — запрос, перезапрос без удалённого', () async {
      final bloc = await opened(overview([summary('a'), summary('b')]));
      bloc.add(const CasesDeleteConfirmed(CaseDeletion('a')));
      await pumpEventQueue();
      stubLoad(Result.success(overview([summary('b')])));

      bloc.add(const CasesRemovalToastClosed(CaseDeletion('a')));
      await pumpEventQueue();

      expect(removals.sent, [const CaseDeletion('a')]);
      expect(bloc.state.visible?.cases.map((item) => item.summary?.id), ['b']);
    });

    test('два удаления подряд: закрылся тост первого — второе ждёт', () async {
      final bloc = await opened(overview([summary('a'), summary('b')]));
      bloc
        ..add(const CasesDeleteConfirmed(CaseDeletion('a')))
        ..add(const CasesDeleteConfirmed(CaseDeletion('b')));
      await pumpEventQueue();
      stubLoad(Result.success(overview([summary('b')])));

      // Тост B вытеснил тост A — A уходит, B нет.
      bloc.add(const CasesRemovalToastClosed(CaseDeletion('a')));
      await pumpEventQueue();

      expect(removals.sent, [const CaseDeletion('a')]);
      expect(bloc.state.visible?.cases, isEmpty);

      bloc.add(const CasesRemovalUndone(CaseDeletion('b')));
      await pumpEventQueue();

      expect(bloc.state.visible?.cases.map((item) => item.summary?.id), ['b']);
      expect(removals.sent, [const CaseDeletion('a')]);
    });

    test('удалено последнее — пусто, пока висит тост', () async {
      final bloc = await opened(overview([summary('a')]));

      bloc.add(const CasesDeleteConfirmed(CaseDeletion('a')));
      await pumpEventQueue();

      expect(bloc.state.shownPhase, CasesPhase.empty);
    });

    test('удаление не ушло — карточка вернулась, тост «Повторить»', () async {
      final bloc = await opened(overview([summary('a')]));
      final commands = record(bloc);
      removals.failing.add(const CaseDeletion('a'));
      bloc.add(const CasesDeleteConfirmed(CaseDeletion('a')));
      await pumpEventQueue();

      bloc.add(const CasesRemovalToastClosed(CaseDeletion('a')));
      await pumpEventQueue();

      expect(bloc.state.visible?.cases, hasLength(1));
      final toast = commands.whereType<CasesActionToastCommand>().single;
      expect(toast.toast, CasesActionToast.deleteFailed);
      expect(toast.retry, const CasesRemovalRetried(CaseDeletion('a')));
    });

    test('ушли с S2 — ожидающее удаление уходит', () async {
      final bloc = await opened(overview([summary('a')]));
      bloc.add(const CasesDeleteConfirmed(CaseDeletion('a')));
      await pumpEventQueue();

      await bloc.close();

      expect(removals.sent, [const CaseDeletion('a')]);
    });

    test('завершение: тост success и перезапрос', () async {
      final bloc = await opened(overview([summary('a')]));
      final commands = record(bloc);
      when(() => setArchived(any()))
          .thenAnswer((_) async => Result.success(caseEntity(id: 'a')));

      bloc.add(const CasesArchiveConfirmed('a'));
      await pumpEventQueue();

      verify(
        () => setArchived(
          const SetCaseArchivedParams(caseId: 'a', isArchived: true),
        ),
      ).called(1);
      expect(
        (commands.single as CasesActionToastCommand).toast,
        CasesActionToast.archived,
      );
      verify(() => load(any())).called(2);
    });

    test('завершение не удалось — тост ошибки с «Повторить»', () async {
      final bloc = await opened(overview([summary('a')]));
      final commands = record(bloc);
      when(() => setArchived(any()))
          .thenAnswer((_) async => Result.failure(const NoConnectionFailure()));

      bloc.add(const CasesArchiveConfirmed('a'));
      await pumpEventQueue();

      final toast = commands.single as CasesActionToastCommand;
      expect(toast.toast, CasesActionToast.archiveFailed);
      expect(toast.retry, const CasesArchiveConfirmed('a'));
    });

    test('идёт ход (409) — тост без «Повторить»', () async {
      final bloc = await opened(overview([summary('a')]));
      final commands = record(bloc);
      when(() => setArchived(any())).thenAnswer(
        (_) async => Result.failure(const TurnInProgressFailure(turnId: 't')),
      );

      bloc.add(const CasesArchiveConfirmed('a'));
      await pumpEventQueue();

      final toast = commands.single as CasesActionToastCommand;
      expect(toast.toast, CasesActionToast.archiveFailed);
      expect(toast.retry, isNull);
    });

    test('«Завершённые» — свёрнутость запоминается', () async {
      final bloc = await opened(overview([summary('a')]));
      expect(bloc.state.isArchivedExpanded, isFalse);

      bloc.add(const CasesArchivedToggled());
      await pumpEventQueue();

      expect(bloc.state.isArchivedExpanded, isTrue);
      expect(prefs.collapsed, isFalse);
    });
  });
}
