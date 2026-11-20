import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_route.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:intake/domain/entities/sync_outcome.dart';
import 'package:intake/presentation/flow/bloc/intake_flow_bloc.dart';
import 'package:intake/presentation/flow/intake_session.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/commands.dart';
import '../../support/intake_mocks.dart';

void main() {
  late IntakeMocks mocks;
  late IntakeSession session;

  const stored = IntakeDraft(
    step: IntakeStep.writ,
    completedSteps: {
      IntakeStep.status,
      IntakeStep.parties,
      IntakeStep.children,
    },
    parties: PartiesDraft(creditorFullName: 'Иванова Мария Сергеевна'),
    // Сумма долга и регион обязательны: без них вход дальше S4.4 не пустит.
    enforcement: EnforcementDraft(
      status: EnforcementStatus.active,
      debtAmount: 320000,
      region: '77',
    ),
  );

  setUpAll(() => registerFallbackValue(const EmptyUseCaseParams()));

  setUp(() {
    mocks = IntakeMocks();
    session = IntakeSession();
    when(() => mocks.syncDraft(any()))
        .thenAnswer((_) async => const Result.success(SyncDeferred()));
  });

  tearDown(() => mocks.syncService.dispose());

  IntakeFlowBloc build() => IntakeFlowBloc(
    readDraft: mocks.readDraft,
    syncDraft: mocks.syncDraft,
    syncService: mocks.syncService,
    session: session,
    loadCaseDraft: mocks.loadCaseDraft,
    submitCaseEdit: mocks.submitCaseEdit,
  );

  void stubDraft(IntakeDraft? draft) => when(() => mocks.readDraft(any()))
      .thenAnswer((_) async => Result<AppFailure, IntakeDraft?>.success(draft));

  /// Черновик с указателем на [step]. Дальше S4.6 вход пускает только
  /// с пройденным S4.6 — шаг отмечен пройденным.
  IntakeDraft storedOn(IntakeStep step) => stored.copyWith(
    step: step,
    completedSteps: step.index > IntakeStep.debtor.index
        ? {...stored.completedSteps, IntakeStep.debtor}
        : null,
  );

  /// Анкета, открытая на [step]: вход прочитал черновик с указателем.
  Future<IntakeFlowBloc> openedOn(IntakeStep step) async {
    stubDraft(storedOn(step));
    final bloc = build()..add(const IntakeFlowStartedEvent());
    await pumpEventQueue();

    return bloc;
  }

  group('вход', () {
    blocTest<IntakeFlowBloc, IntakeFlowState>(
      'черновик есть — сессия с ним, шаг указателя без анимации',
      setUp: () => stubDraft(stored),
      build: build,
      act: (bloc) => bloc.add(const IntakeFlowStartedEvent()),
      expect: () => <IntakeFlowState>[
        IntakeFlowState(
          status: IntakeFlowStatus.opened,
          step: IntakeStep.writ,
          enforcementStatus: EnforcementStatus.active,
          chrome: IntakeStepChrome.of(IntakeStep.writ, IntakeRoute.full),
          visit: 1,
        ),
      ],
      verify: (_) {
        expect(session.draft, stored);
        // Повтор отправки на входе и на выходе: `blocTest` закрывает блок
        // до `verify`.
        verify(() => mocks.syncDraft(any())).called(2);
      },
    );

    blocTest<IntakeFlowBloc, IntakeFlowState>(
      'черновика нет — пустая сессия и S4.1',
      setUp: () => stubDraft(null),
      build: build,
      act: (bloc) => bloc.add(const IntakeFlowStartedEvent()),
      expect: () => const <IntakeFlowState>[
        IntakeFlowState(status: IntakeFlowStatus.opened, visit: 1),
      ],
      verify: (_) => expect(session.draft, const IntakeDraft()),
    );

    blocTest<IntakeFlowBloc, IntakeFlowState>(
      'на S4.5 кнопка — «к ситуации» ещё до отчёта тела',
      setUp: () => stubDraft(storedOn(IntakeStep.submissions)),
      build: build,
      act: (bloc) => bloc.add(const IntakeFlowStartedEvent()),
      verify: (bloc) =>
          expect(bloc.state.chrome.action, IntakeAction.toSituationEmpty),
    );
  });

  test('вход: черновик на S4.5 без суммы долга — S4.4 (AG-0024)', () async {
    stubDraft(
      const IntakeDraft(
        step: IntakeStep.submissions,
        completedSteps: {IntakeStep.status, IntakeStep.enforcement},
      ),
    );
    final bloc = build()..add(const IntakeFlowStartedEvent());
    await pumpEventQueue();

    expect(bloc.state.step, IntakeStep.enforcement);
    await bloc.close();
  });

  test(
    'вход: черновик на S4.5 без пройденного S4.6 — S4.6 (AG-0025)',
    () async {
      stubDraft(stored.copyWith(step: IntakeStep.submissions));
      final bloc = build()..add(const IntakeFlowStartedEvent());
      await pumpEventQueue();

      expect(bloc.state.step, IntakeStep.debtor);
      expect(bloc.state.direction, IntakeStepDirection.none);
      expect(bloc.state.chrome.action, IntakeAction.next);
      await bloc.close();
    },
  );

  group('шаги', () {
    test('сохранён — следующий шаг вперёд, кнопка нового шага', () async {
      final bloc = await openedOn(IntakeStep.children);
      bloc.add(
        const IntakeStepChromeChangedEvent(
          IntakeStep.children,
          IntakeStepChrome(isSaving: true),
        ),
      );
      await pumpEventQueue();

      bloc.add(const IntakeStepSavedEvent(IntakeStep.children));
      await pumpEventQueue();

      expect(bloc.state.step, IntakeStep.writ);
      expect(bloc.state.direction, IntakeStepDirection.forward);
      expect(bloc.state.chrome, const IntakeStepChrome());
      expect(bloc.state.visit, 2);
      await bloc.close();
    });

    test('сохранён чужой шаг — анкета стоит', () async {
      final bloc = await openedOn(IntakeStep.writ);

      bloc.add(const IntakeStepSavedEvent(IntakeStep.children));
      await pumpEventQueue();

      expect(bloc.state.step, IntakeStep.writ);
      await bloc.close();
    });

    test('S4.4 → S4.6: «О должнике» пятым, кнопка — «Дальше»', () async {
      final bloc = await openedOn(IntakeStep.enforcement);

      bloc.add(const IntakeStepSavedEvent(IntakeStep.enforcement));
      await pumpEventQueue();

      expect(bloc.state.step, IntakeStep.debtor);
      expect(bloc.state.direction, IntakeStepDirection.forward);
      expect(bloc.state.chrome.action, IntakeAction.next);
      await bloc.close();
    });

    test('S4.6 → S4.5: кнопка «Ничего не подавали — к ситуации»', () async {
      final bloc = await openedOn(IntakeStep.debtor);

      bloc.add(const IntakeStepSavedEvent(IntakeStep.debtor));
      await pumpEventQueue();

      expect(bloc.state.step, IntakeStep.submissions);
      expect(bloc.state.chrome.action, IntakeAction.toSituationEmpty);
      await bloc.close();
    });

    test('«назад» с S4.5 — S4.6, с S4.6 — S4.4', () async {
      final bloc = await openedOn(IntakeStep.submissions);

      bloc.add(const IntakeBackRequestedEvent());
      await pumpEventQueue();
      expect(bloc.state.step, IntakeStep.debtor);

      bloc.add(const IntakeBackRequestedEvent());
      await pumpEventQueue();
      expect(bloc.state.step, IntakeStep.enforcement);
      expect(bloc.state.direction, IntakeStepDirection.backward);
      await bloc.close();
    });

    test('«назад» — предыдущий шаг назад', () async {
      final bloc = await openedOn(IntakeStep.writ);

      bloc.add(const IntakeBackRequestedEvent());
      await pumpEventQueue();

      expect(bloc.state.step, IntakeStep.children);
      expect(bloc.state.direction, IntakeStepDirection.backward);
      await bloc.close();
    });

    test('«назад» с шага статуса — выход, шаг не меняется', () async {
      final bloc = await openedOn(IntakeStep.status);
      final commands = recordCommands(bloc);

      bloc.add(const IntakeBackRequestedEvent());
      await pumpEventQueue();

      expect(commands, <Matcher>[isA<IntakeLeaveCommand>()]);
      expect(bloc.state.step, IntakeStep.status);
      await bloc.close();
    });

    test('«назад» с S4.1 — шаг статуса (D73)', () async {
      final bloc = await openedOn(IntakeStep.parties);

      bloc.add(const IntakeBackRequestedEvent());
      await pumpEventQueue();

      expect(bloc.state.step, IntakeStep.status);
      await bloc.close();
    });

    test(
      'короткая ветка: S4.4 последний — кнопка «к ситуации», после — S5',
      () async {
        stubDraft(
          stored.copyWith(
            step: IntakeStep.enforcement,
            enforcement: const EnforcementDraft(
              status: EnforcementStatus.closed,
              debtAmount: 0,
              region: '77',
            ),
          ),
        );
        final bloc = build()..add(const IntakeFlowStartedEvent());
        await pumpEventQueue();
        final commands = recordCommands(bloc);

        expect(bloc.state.route.count, 5);
        expect(bloc.state.chrome.action, IntakeAction.toSituation);

        bloc.add(const IntakeStepSavedEvent(IntakeStep.enforcement));
        await pumpEventQueue();

        expect(commands, <Matcher>[isA<IntakeOpenSituationCommand>()]);
        expect(bloc.state.step, IntakeStep.enforcement);
        await bloc.close();
      },
    );

    test(
      'шаг статуса сменил ветку — следующий шаг по новому маршруту',
      () async {
        final bloc = await openedOn(IntakeStep.status);
        session.draft = session.draft.withStatusChanged(
          EnforcementStatus.notOpened,
        );

        bloc.add(const IntakeStepSavedEvent(IntakeStep.status));
        await pumpEventQueue();

        expect(bloc.state.step, IntakeStep.parties);
        expect(bloc.state.enforcementStatus, EnforcementStatus.notOpened);
        // «Не возбуждено» без ответа о листе — по длинной ветке (D84).
        expect(bloc.state.route.count, 4);
        await bloc.close();
      },
    );

    test('анкета пройдена — к ситуации', () async {
      final bloc = await openedOn(IntakeStep.submissions);
      final commands = recordCommands(bloc);

      bloc.add(const IntakeFinishedEvent());
      await pumpEventQueue();

      expect(commands, <Matcher>[isA<IntakeOpenSituationCommand>()]);
      expect(bloc.state.step, IntakeStep.submissions);
      await bloc.close();
    });
  });

  group('кнопка оболочки', () {
    test('нажатие — команда телу текущего шага', () async {
      final bloc = await openedOn(IntakeStep.writ);
      final commands = recordCommands(bloc);

      bloc.add(const IntakeActionTappedEvent());
      await pumpEventQueue();

      expect(commands, <Matcher>[
        isA<IntakeSubmitStepCommand>().having(
          (command) => command.step,
          'step',
          IntakeStep.writ,
        ),
      ]);
      await bloc.close();
    });

    test('во время сохранения — ни кнопка, ни «назад»', () async {
      final bloc = await openedOn(IntakeStep.writ);
      final commands = recordCommands(bloc);
      bloc.add(
        const IntakeStepChromeChangedEvent(
          IntakeStep.writ,
          IntakeStepChrome(isSaving: true),
        ),
      );
      await pumpEventQueue();

      bloc
        ..add(const IntakeActionTappedEvent())
        ..add(const IntakeBackRequestedEvent());
      await pumpEventQueue();

      expect(commands, isEmpty);
      expect(bloc.state.step, IntakeStep.writ);
      expect(bloc.state.chrome.isSaving, isTrue);
      await bloc.close();
    });

    test('пока черновик читается — нажатие не уходит', () async {
      final reading = Completer<Result<AppFailure, IntakeDraft?>>();
      when(() => mocks.readDraft(any())).thenAnswer((_) => reading.future);
      final bloc = build();
      final commands = recordCommands(bloc);

      bloc
        ..add(const IntakeFlowStartedEvent())
        ..add(const IntakeActionTappedEvent());
      await pumpEventQueue();

      expect(commands, isEmpty);
      reading.complete(const Result.success(null));
      await bloc.close();
    });

    test('отчёт ушедшего шага кнопку не трогает', () async {
      final bloc = await openedOn(IntakeStep.children);
      bloc.add(const IntakeStepSavedEvent(IntakeStep.children));
      await pumpEventQueue();

      // Тело S4.2 ещё уезжает и сообщает, что сохранение кончилось.
      bloc.add(
        const IntakeStepChromeChangedEvent(
          IntakeStep.children,
          IntakeStepChrome(isSaving: true),
        ),
      );
      await pumpEventQueue();

      expect(bloc.state.step, IntakeStep.writ);
      expect(bloc.state.chrome, const IntakeStepChrome());
      await bloc.close();
    });

    test('отчёт текущего шага — в состояние', () async {
      final bloc = await openedOn(IntakeStep.submissions);

      bloc.add(
        const IntakeStepChromeChangedEvent(
          IntakeStep.submissions,
          IntakeStepChrome(isSaving: true, action: IntakeAction.toSituation),
        ),
      );
      await pumpEventQueue();

      expect(
        bloc.state.chrome,
        const IntakeStepChrome(
          isSaving: true,
          action: IntakeAction.toSituation,
        ),
      );
      await bloc.close();
    });
  });

  group('выход', () {
    test('закрытие анкеты — второй повтор отправки', () async {
      stubDraft(stored);
      final bloc = build()..add(const IntakeFlowStartedEvent());
      await pumpEventQueue();

      await bloc.close();

      verify(() => mocks.syncDraft(any())).called(2);
    });

    test('вышли, не дождавшись черновика, — повтор всё равно уходит', () async {
      stubDraft(stored);
      final bloc = build();

      await bloc.close();

      verify(() => mocks.syncDraft(any())).called(1);
    });
  });

  group('исходы отправки', () {
    test(
      'дело удалено — команда один раз, сколько бы исходов ни пришло',
      () async {
        stubDraft(stored);
        final bloc = build();
        final commands = recordCommands(bloc);
        bloc.add(const IntakeFlowStartedEvent());
        await pumpEventQueue();

        mocks.syncService
          ..emit(const SyncCaseGone())
          ..emit(const SyncCaseGone());
        await pumpEventQueue();

        expect(commands.whereType<IntakeCaseGoneCommand>(), hasLength(1));
        expect(bloc.state.status, IntakeFlowStatus.caseGone);
        await bloc.close();
      },
    );

    test('дело удалено — на выходе черновик не шлётся', () async {
      stubDraft(stored);
      final bloc = build()..add(const IntakeFlowStartedEvent());
      await pumpEventQueue();
      mocks.syncService.emit(const SyncCaseGone());
      await pumpEventQueue();

      await bloc.close();

      // Только повтор на входе.
      verify(() => mocks.syncDraft(any())).called(1);
    });

    test('отложено и отправлено экран не показывает', () async {
      stubDraft(stored);
      final bloc = build();
      final commands = recordCommands(bloc);
      bloc.add(const IntakeFlowStartedEvent());
      await pumpEventQueue();

      mocks.syncService
        ..emit(const SyncDeferred())
        ..emit(const SyncSynced('case-1', caseTitle: 'Дело'));
      await pumpEventQueue();

      expect(commands.whereType<IntakeCaseGoneCommand>(), isEmpty);
      expect(bloc.state.status, IntakeFlowStatus.opened);
      await bloc.close();
    });

    test('дело удалено, пока читался черновик, — шаг не открывается', () async {
      final reading = Completer<Result<AppFailure, IntakeDraft?>>();
      when(() => mocks.readDraft(any())).thenAnswer((_) => reading.future);
      final bloc = build();
      final commands = recordCommands(bloc);

      bloc.add(const IntakeFlowStartedEvent());
      await pumpEventQueue();
      mocks.syncService.emit(const SyncCaseGone());
      await pumpEventQueue();
      reading.complete(const Result.success(stored));
      await pumpEventQueue();

      expect(bloc.state.status, IntakeFlowStatus.caseGone);
      expect(commands.whereType<IntakeCaseGoneCommand>(), hasLength(1));
      await bloc.close();
    });
  });
}
