import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:submissions/domain/entities/my_submissions_data.dart';
import 'package:submissions/domain/entities/submissions_form_outcome.dart';
import 'package:submissions/domain/entities/submissions_target.dart';
import 'package:submissions/domain/my_submissions_builder.dart';
import 'package:submissions/domain/usecases/load_my_submissions_use_case.dart';
import 'package:submissions/presentation/bloc/my_submissions_bloc.dart';

import '../support/submissions_fixture.dart';

class _MockLoad extends Mock implements LoadMySubmissionsUseCase {}

void main() {
  late _MockLoad load;

  const target = SubmissionsTarget(
    caseId: SubmissionsFixture.caseId,
    caseTitle: SubmissionsFixture.caseTitle,
    turnId: SubmissionsFixture.turnId,
  );

  MySubmissionsData data([Case? caseEntity]) => MySubmissionsBuilder.build(
    caseEntity: caseEntity ?? SubmissionsFixture.caseEntity(),
    catalog: SubmissionsFixture.catalog,
    plan: SubmissionsFixture.plan,
  );

  setUpAll(() => registerFallbackValue(const LoadMySubmissionsParams(target)));

  setUp(() => load = _MockLoad());

  void stub(Result<AppFailure, MySubmissionsData> result) =>
      when(() => load(any())).thenAnswer((_) async => result);

  MySubmissionsBloc build() => MySubmissionsBloc(target: target, load: load);

  List<MySubmissionsCommand> record(MySubmissionsBloc bloc) {
    final commands = <MySubmissionsCommand>[];
    bloc.uiCommandsStream.listen(commands.add);

    return commands;
  }

  Future<MySubmissionsBloc> opened([MySubmissionsData? shown]) async {
    stub(Result.success(shown ?? data()));
    final bloc = build()..add(const MySubmissionsRequested());
    await pumpEventQueue();

    return bloc;
  }

  group('загрузка', () {
    test('список, вкладка по умолчанию «Активные»', () async {
      final bloc = await opened();

      expect(bloc.state.phase, MySubmissionsPhase.list);
      expect(bloc.state.tab, SubmissionTab.active);
      expect(bloc.state.items, hasLength(5));
      await bloc.close();
    });

    test('только sent — по умолчанию «С ответом», пустая', () async {
      final bloc = await opened(
        data(SubmissionsFixture.caseEntity([SubmissionsFixture.sent])),
      );

      expect(bloc.state.phase, MySubmissionsPhase.list);
      expect(bloc.state.tab, SubmissionTab.answered);
      expect(bloc.state.items, isEmpty);
      await bloc.close();
    });

    test('подач нет — «Нет подач»', () async {
      final bloc = await opened(data(SubmissionsFixture.caseEntity([])));

      expect(bloc.state.phase, MySubmissionsPhase.empty);
      await bloc.close();
    });

    for (final (failure, error) in <(AppFailure, MySubmissionsError)>[
      (const NoConnectionFailure(), MySubmissionsError.offline),
      (const NetworkInfraFailure(statusCode: 503), MySubmissionsError.server),
      (const CaseNotFoundFailure(), MySubmissionsError.notFound),
    ]) {
      test('${failure.runtimeType} — ошибка $error', () async {
        stub(Result.failure(failure));
        final bloc = build()..add(const MySubmissionsRequested());
        await pumpEventQueue();

        expect(bloc.state.phase, MySubmissionsPhase.error);
        expect(bloc.state.error, error);
        await bloc.close();
      });
    }

    test('401 — без ошибки на экране', () async {
      stub(const Result.failure(UnauthorizedFailure(statusCode: 401)));
      final bloc = build()..add(const MySubmissionsRequested());
      await pumpEventQueue();

      expect(bloc.state.phase, MySubmissionsPhase.loading);
      await bloc.close();
    });
  });

  group('действия', () {
    test('вкладка — фильтр без перехода', () async {
      final bloc = await opened()
        ..add(const MySubmissionsTabSelected(SubmissionTab.all));
      await pumpEventQueue();

      expect(bloc.state.tab, SubmissionTab.all);
      expect(bloc.state.items, hasLength(12));
      await bloc.close();
    });

    test(
      'карточка, «Ответ пришёл», «Добавить дату» — правка с фокусом',
      () async {
        final bloc = await opened();
        final commands = record(bloc);

        bloc
          ..add(MySubmissionsCardTapped(SubmissionsFixture.id(1)))
          ..add(MySubmissionsResponseArrivedTapped(SubmissionsFixture.id(3)))
          ..add(MySubmissionsAddDeliveryTapped(SubmissionsFixture.id(4)));
        await pumpEventQueue();

        final requests = [
          for (final command in commands.cast<MySubmissionsOpenEditCommand>())
            (command.request.submission.id, command.request.focus),
        ];
        expect(requests, [
          (SubmissionsFixture.id(1), SubmissionEditFocus.none),
          (SubmissionsFixture.id(3), SubmissionEditFocus.response),
          (SubmissionsFixture.id(4), SubmissionEditFocus.deliveredAt),
        ]);
        final first = commands.first as MySubmissionsOpenEditCommand;
        expect(first.request.caseId, SubmissionsFixture.caseId);
        expect(first.request.track, SubmissionsFixture.waiting.$2);
        await bloc.close();
      },
    );

    test('выход в плане — со шагом; не в плане — без шага', () async {
      final bloc = await opened();
      final commands = record(bloc);

      bloc
        ..add(MySubmissionsExitTapped(SubmissionsFixture.id(3)))
        ..add(MySubmissionsExitTapped(SubmissionsFixture.id(7)))
        ..add(MySubmissionsExitTapped(SubmissionsFixture.id(1)));
      await pumpEventQueue();

      final exits = commands.cast<MySubmissionsOpenExitCommand>();
      expect(exits, hasLength(2));
      expect(exits.first.templateId, SubmissionsFixture.complaint);
      expect(exits.first.step?.number, 3);
      expect(exits.last.step, isNull);
      await bloc.close();
    });

    test('«Отметить подачу» и «Назад» без изменений', () async {
      final bloc = await opened();
      final commands = record(bloc);

      bloc
        ..add(const MySubmissionsMarkTapped())
        ..add(const MySubmissionsBackTapped());
      await pumpEventQueue();

      expect(
        (commands.first as MySubmissionsOpenMarkCommand).caseId,
        SubmissionsFixture.caseId,
      );
      expect((commands.last as MySubmissionsCloseCommand).changed, isFalse);
      await bloc.close();
    });
  });

  group('итог формы', () {
    test(
      'изменено — список из пришедшего дела, вкладка та же, changed',
      () async {
        final bloc = await opened()
          ..add(const MySubmissionsTabSelected(SubmissionTab.all));
        await pumpEventQueue();
        final changedCase = SubmissionsFixture.caseEntity([
          SubmissionsFixture.waiting,
        ]);
        stub(Result.success(data(changedCase)));

        bloc.add(
          MySubmissionsFormFinished(SubmissionsCaseChanged(changedCase)),
        );
        await pumpEventQueue();

        final params =
            verify(() => load(captureAny())).captured.last
                as LoadMySubmissionsParams;
        expect(params.caseEntity, changedCase);
        expect(bloc.state.tab, SubmissionTab.all);
        expect(bloc.state.items, hasLength(1));
        expect(bloc.state.changed, isTrue);
        await bloc.close();
      },
    );

    test('удалено последнее — тост и «Нет подач»', () async {
      final bloc = await opened();
      final commands = record(bloc);
      final emptyCase = SubmissionsFixture.caseEntity([]);
      stub(Result.success(data(emptyCase)));

      bloc.add(
        MySubmissionsFormFinished(SubmissionsSubmissionRemoved(emptyCase)),
      );
      await pumpEventQueue();

      expect(commands.single, isA<MySubmissionsDeletedToast>());
      expect(bloc.state.phase, MySubmissionsPhase.empty);
      expect(bloc.state.changed, isTrue);
      await bloc.close();
    });

    test('подачи нет — тост, дело перечитать', () async {
      final bloc = await opened();
      final commands = record(bloc);

      bloc.add(const MySubmissionsFormFinished(SubmissionsSubmissionGone()));
      await pumpEventQueue();

      expect(commands.single, isA<MySubmissionsGoneToast>());
      verify(() => load.forgetCase()).called(1);
      await bloc.close();
    });

    test('дела нет — 404', () async {
      final bloc = await opened()
        ..add(const MySubmissionsFormFinished(SubmissionsCaseGone()));
      await pumpEventQueue();

      expect(bloc.state.phase, MySubmissionsPhase.error);
      expect(bloc.state.error, MySubmissionsError.notFound);
      await bloc.close();
    });

    test('завершили на другом устройстве — перечитать дело (Д-112)', () async {
      final bloc = await opened();
      clearInteractions(load);
      stub(
        Result.success(
          data(SubmissionsFixture.caseEntity(null, CaseStatus.archived)),
        ),
      );

      bloc.add(const MySubmissionsFormFinished(SubmissionsCaseArchived()));
      await pumpEventQueue();

      verify(() => load.forgetCase()).called(1);
      verify(() => load(any())).called(1);
      expect(bloc.state.changed, isTrue);
      expect(bloc.state.isReadOnly, isTrue);
      await bloc.close();
    });

    test('«назад» с формы — ничего', () async {
      final bloc = await opened();
      clearInteractions(load);

      bloc.add(const MySubmissionsFormFinished(null));
      await pumpEventQueue();

      verifyNever(() => load(any()));
      expect(bloc.state.changed, isFalse);
      await bloc.close();
    });

    test('тихое обновление без сети — список остаётся', () async {
      final bloc = await opened();
      stub(const Result.failure(NoConnectionFailure()));

      bloc.add(
        MySubmissionsFormFinished(
          SubmissionsCaseChanged(SubmissionsFixture.caseEntity()),
        ),
      );
      await pumpEventQueue();

      expect(bloc.state.phase, MySubmissionsPhase.list);
      await bloc.close();
    });
  });

  group('возврат с S9', () {
    test('с изменениями — дело перечитать, «Назад» отдаёт changed', () async {
      final bloc = await opened();
      final commands = record(bloc);

      bloc
        ..add(const MySubmissionsExitClosed(changed: true))
        ..add(const MySubmissionsBackTapped());
      await pumpEventQueue();

      verify(() => load.forgetCase()).called(1);
      expect((commands.last as MySubmissionsCloseCommand).changed, isTrue);
      await bloc.close();
    });

    test('без изменений — ничего', () async {
      final bloc = await opened();

      bloc.add(const MySubmissionsExitClosed(changed: false));
      await pumpEventQueue();

      verifyNever(() => load.forgetCase());
      await bloc.close();
    });
  });

  test('«К списку дел»', () async {
    final bloc = await opened();
    final commands = record(bloc);

    bloc.add(const MySubmissionsToCasesTapped());
    await pumpEventQueue();

    expect(commands.single, isA<MySubmissionsToCasesCommand>());
    await bloc.close();
  });
}
