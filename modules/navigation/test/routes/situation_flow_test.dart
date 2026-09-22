import 'dart:async';

import 'package:common_base/di.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:network/network.dart';
import 'package:situation/data/repository/situation_draft_repository_impl.dart';
import 'package:situation/situation.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_navigation.dart';

/// Сервер ходов: `POST …/turns` отвечает [failure] или `202` с [turnId].
class _TurnsServer extends Fake implements RestClientService {
  AppFailure? failure;
  String turnId = 'turn-1';
  final List<Object?> bodies = <Object?>[];

  @override
  Future<T> post<T>(
    String url, {
    Object? body,
    Map<String, dynamic>? params,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    DataParser<T>? parser,
  }) async {
    bodies.add(body);
    final failure = this.failure;
    if (failure != null) throw failure;

    return parser!.parse(<String, dynamic>{
      'turn_id': turnId,
      'status': 'processing',
    });
  }
}

/// S5 на настоящем графе: дело открыто с конца анкеты (D50).
void main() {
  late MockTokensService tokensService;
  late _TurnsServer server;

  const situation =
      'Пристав за год ничего не сделал, должник не платит алименты.';

  setUp(() async {
    tokensService = MockTokensService();
    await setUpNavigationDi(tokensService);
    stubSession(tokensService, isLive: true);

    server = _TurnsServer();
    GetIt.instance
      ..unregister<RestClientService>()
      ..registerLazySingleton<RestClientService>(() => server);
  });

  /// Список дел → S5 по делу `case-1`, как её открывает конец анкеты.
  Future<AppRouter> pumpSituation(WidgetTester tester) async {
    // Очередь записей черновика статическая, а у каждого `testWidgets` своя
    // fake-зона: хвост прошлого теста в новой не выполнится.
    SituationDraftRepositoryImpl.resetQueue();
    final settle = tester.pumpAndSettle;
    final router = await pumpNavigation(tester);
    await settle();
    await acceptDisclaimer(tester);
    unawaited(
      router.push(
        SituationRoute(
          args: const SituationArgs(
            caseId: 'case-1',
            caseTitle: 'Иванов П. А.',
          ),
        ),
      ),
    );
    await settle();
    await tester.enterText(find.byType(TextField), situation);
    await settle();

    return router;
  }

  Future<void> analyze(WidgetTester tester) async {
    await tester.tap(find.text('Разобрать ситуацию'));
    await tester.pumpAndSettle();
  }

  testWidgets('202 — стек [список дел, S6], ход с turn_id', (tester) async {
    final router = await pumpSituation(tester);

    await analyze(tester);

    expect(stackOf(router), <String?>[CasesStubRoute.name, TurnStubRoute.name]);
    final args = router.current.args! as TurnStubRouteArgs;
    expect(args.caseId, 'case-1');
    expect(args.turnId, 'turn-1');
    expect(server.bodies.single, const {'message': situation});

    // С S6 «назад» — на список дел, а не в пустую ситуацию.
    await tester.tap(find.text('К списку дел'));
    await tester.pumpAndSettle();
    expect(stackOf(router), <String?>[CasesStubRoute.name]);
  });

  testWidgets('409 turn_in_progress — к идущему ходу', (tester) async {
    server.failure = const ServerFailure<ServerError>(
      statusCode: 409,
      model: ServerError(
        message: 'Case already has a turn in progress',
        code: 'turn_in_progress',
        details: {'code': 'turn_in_progress', 'turn_id': 'turn-0'},
      ),
    );
    final router = await pumpSituation(tester);

    await analyze(tester);

    expect(stackOf(router).last, TurnStubRoute.name);
    expect((router.current.args! as TurnStubRouteArgs).turnId, 'turn-0');
  });

  testWidgets('нет сети — тост, остаёмся на S5 с текстом', (tester) async {
    server.failure = const NoConnectionFailure();
    final router = await pumpSituation(tester);

    await tester.tap(find.text('Разобрать ситуацию'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Нет сети. Проверьте подключение'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
    expect(stackOf(router).last, SituationRoute.name);
    expect(find.text(situation), findsOneWidget);
  });

  group('Стена аккаунта', () {
    /// Сессия кончилась, пока человек писал: гвард пустил, отправка — нет.
    Future<AppRouter> openWall(WidgetTester tester) async {
      final router = await pumpSituation(tester);
      stubSession(tokensService, isLive: false);
      await analyze(tester);

      return router;
    }

    testWidgets('«Создать аккаунт» — S1.2 поверх S5', (tester) async {
      final router = await openWall(tester);

      await tester.tap(find.text('Создать аккаунт'));
      await tester.pumpAndSettle();

      expect(stackOf(router).last, RegisterRoute.name);
      expect(stackOf(router), contains(SituationRoute.name));
      expect(server.bodies, isEmpty);
    });

    testWidgets('«У меня уже есть аккаунт» — S1.1', (tester) async {
      final router = await openWall(tester);

      await tester.tap(find.text('У меня уже есть аккаунт'));
      await tester.pumpAndSettle();

      expect(stackOf(router).last, LoginRoute.name);
    });

    testWidgets('«назад» закрывает стену, S5 с текстом', (tester) async {
      final router = await openWall(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmDialog), findsNothing);
      expect(stackOf(router).last, SituationRoute.name);
      expect(find.text(situation), findsOneWidget);
    });
  });
}
