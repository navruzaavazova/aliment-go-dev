import 'dart:async';

import 'package:common_base/di.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:network/network.dart';
import 'package:situation/data/repository/situation_draft_repository_impl.dart';

import '../support/pump_navigation.dart';

const _assumption = 'Исходим из того, что должник не работает официально.';

/// Сервер итога хода: `turn-ready` — план, `turn-wait` — план без
/// документов, `turn-v2` — новая версия плана, остальное — стоп. Дело
/// и каталог — по адресу запроса. `POST …/turns` — ход `turn-v2` (D58).
class _ResultServer extends Fake implements RestClientService {
  final List<Object?> bodies = <Object?>[];

  static Map<String, dynamic> _plan(String turnId) => <String, dynamic>{
    'id': 'plan-$turnId',
    'case_id': 'case-1',
    'turn_id': turnId,
    'version': turnId == 'turn-v2' ? 2 : 1,
    'stale': false,
    'created_at': turnId == 'turn-v2'
        ? '2026-09-20T10:00:09Z'
        : '2026-09-19T10:00:09Z',
    'missing_fields': <String, dynamic>{},
    'algorithm': 'base',
    'summary': turnId == 'turn-v2'
        ? 'Должник работает — обращаем взыскание на зарплату.'
        : 'Пристав бездействует.',
    'assumptions': turnId == 'turn-v2' ? <String>[] : <String>[_assumption],
    'warnings': <Object>[],
    'steps': [
      {
        'n': 1,
        'kind': 'document',
        'phase': 'now',
        'title': 'Подайте запрос',
        'body': 'Одним визитом',
        'documents': turnId == 'turn-wait'
            ? <String>[]
            : <String>['req_ip_status_info'],
        'condition': null,
        'deadline': null,
      },
    ],
    'documents': [
      if (turnId != 'turn-wait')
        {
          'template_id': 'req_ip_status_info',
          'required': true,
          'condition': null,
        },
    ],
  };

  Map<String, dynamic> _turn(String turnId) => <String, dynamic>{
    'id': turnId,
    'case_id': 'case-1',
    'index': 1,
    'input': {'message': 'Пристав бездействует'},
    'created_at': '2026-09-19T10:00:00Z',
    'completed_at': '2026-09-19T10:00:09Z',
    if (turnId != 'turn-stop') ...{
      'status': 'ready',
      'result': {'status': 'ready', 'plan': _plan(turnId)},
    } else ...{
      'status': 'stop',
      'result': {
        'status': 'stop',
        'reason_code': 'abroad',
        'message': 'К юристу',
      },
    },
  };

  static const _case = <String, dynamic>{
    'id': 'case-1',
    'title': 'Иванов И. И.',
    'status': 'active',
    'plan_status': 'actual',
    'created_at': '2026-09-01T00:00:00Z',
    'updated_at': '2026-09-19T10:00:09Z',
    'facts': {
      'schema_version': 1,
      'situation': {'text': 'Пристав не отвечает полгода.'},
    },
  };

  static const _catalog = <String, dynamic>{
    'version': 'v1',
    'items': [
      {
        'id': 'req_ip_status_info',
        'title': 'Заявление о ходе производства',
        'has_template': true,
      },
    ],
  };

  @override
  Future<RestResponse<T>> getResponse<T>(
    String url, {
    Map<String, dynamic>? params,
    Options? options,
    CancelToken? cancelToken,
    DataParser<T>? parser,
  }) async => RestResponse<T>(
    data: parser!.parse(_turn(url.split('/').last)),
    headers: const {
      'date': ['Sat, 19 Sep 2026 10:00:10 GMT'],
    },
  );

  @override
  Future<T> get<T>(
    String url, {
    Map<String, dynamic>? params,
    Options? options,
    CancelToken? cancelToken,
    DataParser<T>? parser,
  }) async => parser!.parse(url.endsWith('/catalog') ? _catalog : _case);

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

    return parser!.parse(<String, dynamic>{
      'turn_id': 'turn-v2',
      'status': 'processing',
    });
  }
}

/// S6 → S8 на настоящем графе (AG-0015).
void main() {
  late MockTokensService tokensService;
  late _ResultServer server;

  setUpAll(AppDateFormat.ensureInitialized);

  setUp(() async {
    tokensService = MockTokensService();
    await setUpNavigationDi(tokensService);
    stubSession(tokensService, isLive: true);

    server = _ResultServer();
    GetIt.instance
      ..unregister<RestClientService>()
      ..registerLazySingleton<RestClientService>(() => server);
  });

  /// На S6 крутится шиммер скелета — кадры прокручиваются вручную.
  Future<void> frames(WidgetTester tester) async {
    for (var frame = 0; frame < 6; frame++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  /// S6 по ходу [turnId] → S8.
  Future<AppRouter> pumpPlan(WidgetTester tester, String turnId) async {
    // Очередь записей черновика S5 статическая, а fake-зона у каждого
    // `testWidgets` своя — сброс внутри теста, не в `setUp`.
    SituationDraftRepositoryImpl.resetQueue();
    final router = await pumpToCases(tester);
    unawaited(router.push(TurnRoute(caseId: 'case-1', turnId: turnId)));
    await frames(tester);

    return router;
  }

  String fieldText(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).controller!.text;

  testWidgets('ready → S8 по тому же ходу, «назад» — к делу без S6', (
    tester,
  ) async {
    final router = await pumpToCases(tester);
    unawaited(router.push(TurnRoute(caseId: 'case-1', turnId: 'turn-ready')));
    await frames(tester);

    expect(stackOf(router), <String?>[CasesStubRoute.name, PlanRoute.name]);
    expect((router.current.args! as PlanRouteArgs).turnId, 'turn-ready');
    expect(find.text('Пристав бездействует'), findsOneWidget);
    expect(find.text('Заявление о ходе производства'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(stackOf(router), <String?>[
      CasesStubRoute.name,
      CaseHubStubRoute.name,
    ]);
  });

  group('S5 поверх S8 (D58)', () {
    for (final (name, turnId, button) in <(String, String, String)>[
      ('S8 · «Ситуация изменилась»', 'turn-ready', 'Ситуация изменилась'),
      ('S8-wait · «Ситуация изменилась»', 'turn-wait', 'Ситуация изменилась'),
      ('S8-stop · «Изменить ответ»', 'turn-stop', 'Изменить ответ'),
    ]) {
      testWidgets('$name — прошлый текст, «назад» — на ту же S8', (
        tester,
      ) async {
        final router = await pumpPlan(tester, turnId);

        await tester.tap(find.text(button));
        await tester.pumpAndSettle();

        expect(stackOf(router), <String?>[
          CasesStubRoute.name,
          PlanRoute.name,
          SituationRoute.name,
        ]);
        final args = (router.current.args! as SituationRouteArgs).args;
        expect(args.caseId, 'case-1');
        expect(args.caseTitle, 'Иванов И. И.');
        expect(args.previousText, 'Пристав не отвечает полгода.');
        expect(args.disputedAssumption, isNull);
        expect(fieldText(tester), 'Пристав не отвечает полгода.');
        expect(find.text('Дело · Иванов И. И.'), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(stackOf(router), <String?>[CasesStubRoute.name, PlanRoute.name]);
        expect(find.text(button), findsOneWidget);
      });
    }

    testWidgets('«Это не так» → S5 со строкой → S6 → S8 v2, «назад» — к делу', (
      tester,
    ) async {
      final router = await pumpPlan(tester, 'turn-ready');

      await tester.ensureVisible(find.text('Это не так'));
      await tester.tap(find.text('Это не так'));
      await tester.pumpAndSettle();

      expect(stackOf(router).last, SituationRoute.name);
      expect(
        (router.current.args! as SituationRouteArgs).args.disputedAssumption,
        _assumption,
      );
      const message = 'Пристав не отвечает полгода.\n\nНеверно: $_assumption';
      expect(fieldText(tester), message);

      await tester.tap(find.text('Разобрать ситуацию'));
      await frames(tester);
      await frames(tester);

      expect(server.bodies.single, const {'message': message});
      expect(stackOf(router), <String?>[CasesStubRoute.name, PlanRoute.name]);
      expect((router.current.args! as PlanRouteArgs).turnId, 'turn-v2');
      expect(
        find.text('Должник работает — обращаем взыскание на зарплату.'),
        findsOneWidget,
      );
      expect(find.text('Иванов И. И. · план от 20 сентября'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[
        CasesStubRoute.name,
        CaseHubStubRoute.name,
      ]);
    });
  });
}
