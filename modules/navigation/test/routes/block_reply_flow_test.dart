import 'dart:async';

import 'package:common_base/di.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:network/network.dart';

import '../support/pump_navigation.dart';

/// Сервер хода блока: `POST …/turns` — ход `turn-2`, он идёт; банка нет —
/// S7 после ответа его не спрашивает.
class _BlockTurnServer extends Fake implements RestClientService {
  final List<Object?> bodies = <Object?>[];
  final List<String> gets = <String>[];

  @override
  Future<RestResponse<T>> getResponse<T>(
    String url, {
    Map<String, dynamic>? params,
    Options? options,
    CancelToken? cancelToken,
    DataParser<T>? parser,
  }) async => RestResponse<T>(
    data: parser!.parse(<String, dynamic>{
      'id': url.split('/').last,
      'case_id': 'case-1',
      'index': 2,
      'input': {'block_id': 'koap_5_35_1', 'answers': <Object>[]},
      'created_at': '2026-01-01T00:00:00Z',
      'completed_at': null,
      'status': 'processing',
      'stage': 'analyzing',
    }),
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
    gets.add(url);

    return casesScreensGet(url, parser) ?? (throw const NoConnectionFailure());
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

/// Ход блока после ответа пристава (AG-0039, П8): `PlanRouterImpl.updateBlock`
/// открывает `BlockQuestionsRoute` с отпечатком ответа — S7 сразу шлёт ход.
void main() {
  late MockTokensService tokensService;
  late _BlockTurnServer server;

  setUp(() async {
    tokensService = MockTokensService();
    await setUpNavigationDi(tokensService);
    stubSession(tokensService, isLive: true);

    server = _BlockTurnServer();
    GetIt.instance
      ..unregister<RestClientService>()
      ..registerLazySingleton<RestClientService>(() => server);
  });

  testWidgets('S7 блока после ответа — ход {block_id, answers: []} → S6', (
    tester,
  ) async {
    final router = await pumpToCases(tester);
    unawaited(
      router.push(
        BlockQuestionsRoute(
          caseId: 'case-1',
          blockId: 'koap_5_35_1',
          replyKey: 'req_koap_5_35_1:refusal:2026-11-01T00:00:00.000Z',
        ),
      ),
    );
    // На S6 крутится шиммер скелета — кадры прокручиваются вручную.
    for (var frame = 0; frame < 6; frame++) {
      await tester.pump(const Duration(milliseconds: 200));
    }

    expect(server.bodies.single, const {
      'block_id': 'koap_5_35_1',
      'answers': <Object>[],
    });
    // Вопросы — дело модели: банк и дело на клиенте не нужны.
    expect(server.gets.where((url) => url.endsWith('/question-bank')), isEmpty);
    expect(stackOf(router), <String?>[CasesRoute.name, TurnRoute.name]);
    expect((router.current.args! as TurnRouteArgs).turnId, 'turn-2');
  });
}
