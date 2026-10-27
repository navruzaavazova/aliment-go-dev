import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/case_action.dart';
import 'package:cases/domain/entities/case_hub_data.dart';
import 'package:cases/domain/usecases/set_case_archived_use_case.dart';
import 'package:cases/presentation/hub/bloc/case_hub_bloc.dart';
import 'package:cases/presentation/hub/case_hub_view.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/cases_fixture.dart';
import '../support/cases_harness.dart';
import '../support/hub_fixture.dart';

/// S3 — действия с делом и завершённое дело (AG-0031).
void main() {
  setUpAll(() {
    registerFallbackValue('');
    registerFallbackValue(
      const SetCaseArchivedParams(caseId: 'c', isArchived: true),
    );
  });

  group('блок', () {
    late MockLoadCaseHub load;
    late MockSetArchived setArchived;
    late FakeRemovalQueue removals;

    setUp(() {
      load = MockLoadCaseHub();
      setArchived = MockSetArchived();
      removals = FakeRemovalQueue();
    });

    Future<(CaseHubBloc, List<CaseHubCommand>)> opened(CaseHubData data) async {
      when(() => load(any())).thenAnswer((_) async => Result.success(data));
      final bloc = CaseHubBloc(
        caseId: 'case-1',
        load: load,
        setArchived: setArchived,
        removals: removals,
      )..add(const CaseHubRequested());
      await pumpEventQueue();
      final commands = <CaseHubCommand>[];
      bloc.uiCommandsStream.listen(commands.add);

      return (bloc, commands);
    }

    test(
      'more_horiz — тот же шит, что на S2; идёт разбор — неактивен',
      () async {
        final (bloc, commands) = await opened(hubData(activeTurnId: 't'));

        bloc.add(const CaseHubActionsTapped());
        await pumpEventQueue();

        final menu = (commands.single as CaseHubShowActionsCommand).menu;
        expect(menu.caseTitle, 'Пристав бездействует');
        expect(menu.items.map((item) => (item.action, item.isEnabled)), [
          (CaseAction.rename, true),
          (CaseAction.archive, false),
          (CaseAction.delete, true),
        ]);
      },
    );

    test('удаление — в очередь и назад на S2', () async {
      final (bloc, commands) = await opened(hubData());

      bloc
        ..add(const CaseHubActionChosen(CaseAction.delete))
        ..add(const CaseHubDeleteConfirmed());
      await pumpEventQueue();

      final confirm = commands.first as CaseHubConfirmDeleteCommand;
      expect(confirm.details.planVersion, 2);
      expect(removals.waiting, {const CaseDeletion('case-1')});
      expect(commands.last, isA<CaseHubBackCommand>());
    });

    test('завершение — тост и назад на S2', () async {
      when(() => setArchived(any()))
          .thenAnswer((_) async => Result.success(caseEntity()));
      final (bloc, commands) = await opened(hubData());

      bloc.add(const CaseHubArchiveConfirmed());
      await pumpEventQueue();

      expect(
        (commands.first as CaseHubActionToastCommand).toast,
        CaseHubActionToast.archived,
      );
      expect(commands.last, isA<CaseHubBackCommand>());
    });

    test('«Вернуть в работу»: загрузка, тост, перечитать', () async {
      when(() => setArchived(any()))
          .thenAnswer((_) async => Result.success(caseEntity()));
      final (bloc, commands) = await opened(
        hubData(archivedAt: DateTime(2026, 8, 12)),
      );

      bloc.add(const CaseHubRestoreTapped());
      await pumpEventQueue();

      expect(bloc.state.isRestoring, isFalse);
      expect(
        (commands.single as CaseHubActionToastCommand).toast,
        CaseHubActionToast.restored,
      );
      verify(() => load(any())).called(2);
    });

    test(
      '«Вернуть в работу» не удалось — тост «Повторить», S3 тот же',
      () async {
        when(
          () => setArchived(any()),
        ).thenAnswer((_) async => Result.failure(const NoConnectionFailure()));
        final (bloc, commands) = await opened(
          hubData(archivedAt: DateTime(2026, 8, 12)),
        );

        bloc.add(const CaseHubRestoreTapped());
        await pumpEventQueue();

        final toast = commands.single as CaseHubActionToastCommand;
        expect(toast.toast, CaseHubActionToast.restoreFailed);
        expect(toast.retry, const CaseHubRestoreTapped());
        expect(bloc.state.data?.isArchived, isTrue);
      },
    );
  });

  group('экран', () {
    late CasesHarness harness;

    setUp(() async => harness = await CasesHarness.setUp());

    void whenData(CaseHubData data) =>
        when(() => harness.loadHub(any()))
            .thenAnswer((_) async => Result.success(data));

    Future<void> expectGolden(String name) => expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );

    testWidgets('more_horiz — шит «Действия с делом» (s3-menu)', (
      tester,
    ) async {
      whenData(hubData());
      await harness.pumpHub(tester);

      expect(find.bySemanticsLabel('Действия с делом'), findsOneWidget);
      await tester.tap(find.byIcon(AlgIcons.moreHoriz));
      await tester.pumpAndSettle();

      expect(find.text('Удалить дело'), findsOneWidget);
      await expectGolden('s3_menu');
    });

    testWidgets('дело удалили на другом устройстве — без more_horiz', (
      tester,
    ) async {
      whenData(hubData());
      await harness.pumpHub(tester);
      when(() => harness.loadHub(any()))
          .thenAnswer((_) async => Result.failure(const CaseNotFoundFailure()));

      // Тихое перечитывание (возврат на S3) — 404.
      final context = tester.element(find.byType(CaseHubView));
      context.read<CaseHubBloc>().add(const CaseHubRefreshed());
      await tester.pumpAndSettle();

      expect(find.text('Дело не найдено'), findsOneWidget);
      expect(find.byIcon(AlgIcons.moreHoriz), findsNothing);
    });

    testWidgets('идёт разбор — «Завершить» с подписью (s3-menu-analyzing)', (
      tester,
    ) async {
      whenData(hubData(activeTurnId: 't'));
      await harness.pumpHub(tester);

      await tester.tap(find.byIcon(AlgIcons.moreHoriz));
      await tester.pumpAndSettle();

      expect(find.text('Дождитесь, пока соберём план'), findsOneWidget);
      await expectGolden('s3_menu_analyzing');
    });

    testWidgets('завершённое — только чтение, «Вернуть в работу» (s3-closed)', (
      tester,
    ) async {
      whenData(hubData(archivedAt: DateTime(2026, 8, 12)));
      await harness.pumpHub(tester);

      expect(find.text('Иванов П. А. · завершено 12 августа'), findsOneWidget);
      expect(
        find.text(
          'Дело завершено 12 августа. Сроки не считаем, напоминаний нет.',
        ),
        findsOneWidget,
      );
      expect(find.text('План · версия 2'), findsOneWidget);
      expect(find.text('Документы · 9'), findsOneWidget);
      expect(find.text('Ситуация изменилась'), findsNothing);
      expect(find.text('ФАКТЫ'), findsNothing);
      expect(find.text('Вернуть в работу'), findsOneWidget);
      await expectGolden('s3_closed');

      await tester.tap(find.byIcon(AlgIcons.moreHoriz));
      await tester.pumpAndSettle();

      expect(find.text('Вернуть в работу'), findsNWidgets(2));
      expect(find.text('Переименовать'), findsNothing);
    });
  });
}
