import 'dart:async';

import 'package:common_base/di.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:network/network.dart';

import '../support/pump_navigation.dart';

/// Сервер цикла хода: `turn-1` закончился `need_info`, ход с ответами —
/// `turn-2`, он идёт. Банк вопросов — два вопроса: `single` с вариантом
/// `unknown` и `number`, для которого поля нет.
class _CycleServer extends Fake implements RestClientService {
  final List<Object?> bodies = <Object?>[];
  int bankCalls = 0;

  static const _bank = <String, dynamic>{
    'version': 'v1',
    'questions': [
      {
        'id': 'q5_1',
        'block': 'debtor',
        'text': 'Работает ли должник официально?',
        'type': 'single',
        'options': [
          {'value': 'employed', 'label': 'Да, официально'},
          {'value': 'unknown', 'label': 'Не знаю'},
        ],
        'field': 'debtor_profile.employment',
        'ask_when': 'always',
      },
      {
        'id': 'q9_1',
        'block': 'debt',
        'text': 'Какой сейчас долг?',
        'type': 'number',
        'options': <Object>[],
        'field': 'debt.amount',
        'ask_when': 'always',
      },
    ],
  };

  Map<String, dynamic> _turn(String turnId) => <String, dynamic>{
    'id': turnId,
    'case_id': 'case-1',
    'index': turnId == 'turn-1' ? 1 : 2,
    'input': {'message': 'Пристав бездействует'},
    'created_at': '2026-01-01T00:00:00Z',
    'completed_at': null,
    if (turnId == 'turn-1') ...{
      'status': 'need_info',
      'result': {
        'status': 'need_info',
        'round': 1,
        'questions': ['q5_1', 'q9_1'],
        'reason': 'нужно понять занятость должника',
      },
    } else ...{
      'status': 'processing',
      'stage': 'analyzing',
    },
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
      'date': ['Thu, 01 Jan 2026 00:00:05 GMT'],
    },
  );

  @override
  Future<T> get<T>(
    String url, {
    Map<String, dynamic>? params,
    Options? options,
    CancelToken? cancelToken,
    DataParser<T>? parser,
  }) async {
    if (!url.endsWith('/question-bank')) {
      return casesScreensGet(url, parser) ??
          (throw const NoConnectionFailure());
    }
    bankCalls++;

    return parser!.parse(_bank);
  }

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
      'turn_id': 'turn-2',
      'status': 'processing',
    });
  }
}

/// Цикл одного хода на настоящем графе: S6 → S7 → S6 (AG-0014).
void main() {
  late MockTokensService tokensService;
  late _CycleServer server;

  setUp(() async {
    tokensService = MockTokensService();
    await setUpNavigationDi(tokensService);
    stubSession(tokensService, isLive: true);

    server = _CycleServer();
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

  testWidgets('need_info → S7 по тому же ходу, ответы → S6 нового хода', (
    tester,
  ) async {
    final router = await pumpToCases(tester);
    unawaited(router.push(TurnRoute(caseId: 'case-1', turnId: 'turn-1')));
    await frames(tester);

    expect(stackOf(router), <String?>[CasesRoute.name, QuestionsRoute.name]);
    final args = router.current.args! as QuestionsRouteArgs;
    expect(args.turnId, 'turn-1');
    expect(find.text('Уточнение 1 из 3'), findsOneWidget);
    expect(server.bankCalls, 1);

    for (final link in find.text('Не знаю').evaluate().toList().reversed) {
      await tester.ensureVisible(find.byWidget(link.widget));
      await tester.tap(find.byWidget(link.widget));
      await tester.pump();
    }
    await tester.tap(find.text('Продолжить'));
    await frames(tester);

    expect(server.bodies.single, const {
      'answers': [
        {'question_id': 'q5_1', 'value': 'unknown'},
        {'question_id': 'q9_1', 'value': null},
      ],
    });
    expect(stackOf(router), <String?>[CasesRoute.name, TurnRoute.name]);
    expect((router.current.args! as TurnRouteArgs).turnId, 'turn-2');
  });

  testWidgets('«Назад» с S7 — к делу', (tester) async {
    final router = await pumpToCases(tester);
    unawaited(router.push(QuestionsRoute(caseId: 'case-1', turnId: 'turn-1')));
    // Не `pumpAndSettle`: «Продолжить» на S7 активна всегда (D66), а у
    // активной `primaryGlow` свечение не кончается.
    await frames(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(stackOf(router), <String?>[CasesRoute.name, CaseHubRoute.name]);
  });
}
