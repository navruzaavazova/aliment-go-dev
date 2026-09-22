import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/intake_draft.dart';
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
    completedSteps: {IntakeStep.parties, IntakeStep.children},
    parties: PartiesDraft(creditorFullName: 'Иванова Мария Сергеевна'),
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
  );

  void stubDraft(IntakeDraft? draft) => when(() => mocks.readDraft(any()))
      .thenAnswer((_) async => Result<AppFailure, IntakeDraft?>.success(draft));

  group('вход', () {
    blocTest<IntakeFlowBloc, IntakeFlowState>(
      'черновик есть — сессия с ним, шаги до указателя, повтор отправки',
      setUp: () => stubDraft(stored),
      build: build,
      act: (bloc) => bloc.add(const IntakeFlowStartedEvent()),
      expect: () => const <IntakeFlowState>[
        IntakeFlowState(status: IntakeFlowStatus.opened),
      ],
      verify: (_) => expect(session.draft, stored),
    );

    test('команда открыть шаги — до указателя черновика', () async {
      stubDraft(stored);
      final bloc = build();
      final commands = recordCommands(bloc);

      bloc.add(const IntakeFlowStartedEvent());
      await pumpEventQueue();

      expect(commands, <Matcher>[
        isA<IntakeOpenStepsCommand>().having(
          (command) => command.upTo,
          'upTo',
          IntakeStep.writ,
        ),
      ]);
      // Повтор отправки на входе — до выхода из анкеты.
      verify(() => mocks.syncDraft(any())).called(1);
      await bloc.close();
    });

    test('черновика нет — пустая сессия и S4.1', () async {
      stubDraft(null);
      final bloc = build();
      final commands = recordCommands(bloc);

      bloc.add(const IntakeFlowStartedEvent());
      await pumpEventQueue();

      expect(session.draft, const IntakeDraft());
      expect(
        commands.whereType<IntakeOpenStepsCommand>().single.upTo,
        IntakeStep.parties,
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

    test(
      'дело удалено, пока читался черновик, — шаги не открываются',
      () async {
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

        expect(commands.whereType<IntakeOpenStepsCommand>(), isEmpty);
        expect(commands.whereType<IntakeCaseGoneCommand>(), hasLength(1));
        await bloc.close();
      },
    );
  });
}
