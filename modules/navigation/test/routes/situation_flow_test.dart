import 'dart:async';

import 'package:auth/auth.dart';
import 'package:common_base/di.dart';
import 'package:common_base/services.dart';
import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/data/repository/intake_draft_repository_impl.dart';
import 'package:intake/intake.dart';
import 'package:navigation/router_impls/login_router_impl.dart';
import 'package:navigation/router_impls/register_router_impl.dart';
import 'package:navigation/router_impls/verify_email_router_impl.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:network/network.dart';
import 'package:situation/data/repository/situation_draft_repository_impl.dart';
import 'package:situation/situation.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_navigation.dart';

/// Сервер: `POST …/turns` отвечает [failure] или `202` с [turnId];
/// `POST /cases` (дело из анкеты, D51) — [caseFailure] или дело `case-9`.
class _TurnsServer extends Fake implements RestClientService {
  AppFailure? failure;
  AppFailure? caseFailure;
  String turnId = 'turn-1';
  final List<Object?> bodies = <Object?>[];
  final List<String> urls = <String>[];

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
    urls.add(url);

    if (!url.endsWith('/turns')) {
      final caseFailure = this.caseFailure;
      if (caseFailure != null) throw caseFailure;

      return parser!.parse(<String, dynamic>{
        'id': 'case-9',
        'title': 'Иванов П. А.',
        'status': 'draft',
        'plan_status': 'none',
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
        'facts': (body! as Map<String, Object?>)['facts'],
      });
    }

    bodies.add(body);
    final failure = this.failure;
    if (failure != null) throw failure;

    return parser!.parse(<String, dynamic>{
      'turn_id': turnId,
      'status': 'processing',
    });
  }
}

/// S5 на настоящем графе: по готовому делу и после анкеты без дела (D51).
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
    final router = await pumpToCases(tester);
    unawaited(
      router.push(
        SituationRoute(
          args: const SituationArgs.existing(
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

    testWidgets('«Создать аккаунт» — S1.2 поверх S5, возврат на S5', (
      tester,
    ) async {
      final router = await openWall(tester);

      await tester.tap(find.text('Создать аккаунт'));
      await tester.pumpAndSettle();

      expect(stackOf(router).last, RegisterRoute.name);
      expect(stackOf(router), contains(SituationRoute.name));
      expect((router.current.args! as RegisterRouteArgs).exit, AuthExit.back);
      expect(server.bodies, isEmpty);
    });

    testWidgets('«У меня уже есть аккаунт» — S1.1 с возвратом на S5', (
      tester,
    ) async {
      final router = await openWall(tester);

      await tester.tap(find.text('У меня уже есть аккаунт'));
      await tester.pumpAndSettle();

      expect(stackOf(router).last, LoginRoute.name);
      expect((router.current.args! as LoginRouteArgs).exit, AuthExit.back);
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

  group('После анкеты без дела (D51)', () {
    const back = AuthExit.back;

    /// Гость дошёл до S5 после анкеты: черновик анкеты есть, дела нет.
    Future<AppRouter> pumpPending(WidgetTester tester) async {
      SituationDraftRepositoryImpl.resetQueue();
      IntakeDraftRepositoryImpl.resetQueue();
      stubSession(tokensService, isLive: false);
      await IntakeDraftRepositoryImpl(
        secureStorage: GetIt.instance<SecureStorage>(),
        localStorage: GetIt.instance<LocalStorage>(),
        uuid: GetIt.instance<UuidGenerator>(),
        logger: GetIt.instance<Logger>(),
      ).save(const IntakeDraft(completedSteps: {IntakeStep.parties}));
      final router = await pumpToCases(tester);
      unawaited(
        router.push(SituationRoute(args: const SituationArgs.pending())),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), situation);
      await tester.pumpAndSettle();

      return router;
    }

    BuildContext contextOf<T extends Widget>(WidgetTester tester) =>
        tester.element(find.byType(T));

    testWidgets('стена → S1.1 → вход — S5 с текстом, разбор не запущен', (
      tester,
    ) async {
      final router = await pumpPending(tester);
      expect(find.text('Дело · Новое дело'), findsOneWidget);
      await analyze(tester);
      await tester.tap(find.text('У меня уже есть аккаунт'));
      await tester.pumpAndSettle();

      stubSession(tokensService, isLive: true);
      const LoginRouterImpl(exit: back)
          .goToHome(contextOf<LoginScreen>(tester));
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[
        CasesStubRoute.name,
        SituationRoute.name,
      ]);
      expect(find.text(situation), findsOneWidget);
      expect(server.bodies, isEmpty);
    });

    testWidgets('вошёл со стены, «назад» до S2 — кнопки входа нет', (
      tester,
    ) async {
      final router = await pumpPending(tester);
      // Гостю S2 показал кнопку входа — она лежит под S5.
      expect(
        find.text('У меня уже есть аккаунт', skipOffstage: false),
        findsOneWidget,
      );
      await analyze(tester);
      await tester.tap(find.text('У меня уже есть аккаунт'));
      await tester.pumpAndSettle();
      stubSession(tokensService, isLive: true);
      const LoginRouterImpl(exit: back)
          .goToHome(contextOf<LoginScreen>(tester));
      await tester.pumpAndSettle();

      await router.maybePop();
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[CasesStubRoute.name]);
      expect(find.text('Заполнить анкету'), findsOneWidget);
      expect(find.text('У меня уже есть аккаунт'), findsNothing);
    });

    testWidgets('стена → S1.2 → S1.3 → код — S5, S1.4 нет', (tester) async {
      final router = await pumpPending(tester);
      await analyze(tester);
      await tester.tap(find.text('Создать аккаунт'));
      await tester.pumpAndSettle();

      const RegisterRouterImpl(exit: back).goToVerifyEmail(
        contextOf<RegisterScreen>(tester),
        VerifyEmailArgs(
          email: Email.tryParse('user@mail.ru')!,
          resendAfter: const Duration(seconds: 42),
        ),
      );
      await tester.pumpAndSettle();
      stubSession(tokensService, isLive: true);
      const VerifyEmailRouterImpl(exit: back)
          .goToAccountCreated(contextOf<VerifyEmailScreen>(tester));
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[
        CasesStubRoute.name,
        SituationRoute.name,
      ]);
      expect(find.byType(AccountCreatedScreen), findsNothing);
      expect(find.text(situation), findsOneWidget);
    });

    testWidgets('вошёл — «Разобрать» создаёт дело и запускает ход по нему', (
      tester,
    ) async {
      final router = await pumpPending(tester);
      stubSession(tokensService, isLive: true);

      await analyze(tester);

      expect(server.urls.first, isNot(endsWith('/turns')));
      expect(server.urls.last, endsWith('/case-9/turns'));
      expect(stackOf(router), <String?>[
        CasesStubRoute.name,
        TurnStubRoute.name,
      ]);
      expect((router.current.args! as TurnStubRouteArgs).caseId, 'case-9');
    });

    testWidgets('дело не создалось (нет сети) — тост, текст на месте', (
      tester,
    ) async {
      server.caseFailure = const NoConnectionFailure();
      final router = await pumpPending(tester);
      stubSession(tokensService, isLive: true);

      await tester.tap(find.text('Разобрать ситуацию'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Нет сети. Проверьте подключение'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 5));
      expect(stackOf(router).last, SituationRoute.name);
      expect(find.text(situation), findsOneWidget);
      expect(server.bodies, isEmpty);
    });
  });
}
