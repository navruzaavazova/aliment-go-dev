import 'dart:async';

import 'package:common_base/di.dart';
import 'package:common_base/localization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:network/network.dart';

import '../support/pump_navigation.dart';

/// Сервер итога хода: `turn-ready` — план, `turn-stop` — стоп. Дело и
/// каталог — по адресу запроса.
class _ResultServer extends Fake implements RestClientService {
  static const _plan = <String, dynamic>{
    'id': 'plan-1',
    'case_id': 'case-1',
    'turn_id': 'turn-ready',
    'version': 1,
    'stale': false,
    'created_at': '2026-09-19T10:00:09Z',
    'missing_fields': <String, dynamic>{},
    'algorithm': 'base',
    'summary': 'Пристав бездействует.',
    'assumptions': <String>[],
    'warnings': <Object>[],
    'steps': [
      {
        'n': 1,
        'kind': 'document',
        'phase': 'now',
        'title': 'Подайте запрос',
        'body': 'Одним визитом',
        'documents': ['req_ip_status_info'],
        'condition': null,
        'deadline': null,
      },
    ],
    'documents': [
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
    if (turnId == 'turn-ready') ...{
      'status': 'ready',
      'result': {'status': 'ready', 'plan': _plan},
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
}

/// S6 → S8 на настоящем графе (AG-0015).
void main() {
  late MockTokensService tokensService;

  setUpAll(AppDateFormat.ensureInitialized);

  setUp(() async {
    tokensService = MockTokensService();
    await setUpNavigationDi(tokensService);
    stubSession(tokensService, isLive: true);

    GetIt.instance
      ..unregister<RestClientService>()
      ..registerLazySingleton<RestClientService>(_ResultServer.new);
  });

  /// На S6 крутится шиммер скелета — кадры прокручиваются вручную.
  Future<void> frames(WidgetTester tester) async {
    for (var frame = 0; frame < 6; frame++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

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

  testWidgets('stop → S8-stop, «Изменить ответ» — S5 поверх дела', (
    tester,
  ) async {
    final router = await pumpToCases(tester);
    unawaited(router.push(TurnRoute(caseId: 'case-1', turnId: 'turn-stop')));
    await frames(tester);

    expect(find.text('Разбор остановлен'), findsOneWidget);

    await tester.tap(find.text('Изменить ответ'));
    await tester.pumpAndSettle();

    expect(stackOf(router), <String?>[
      CasesStubRoute.name,
      CaseHubStubRoute.name,
      SituationRoute.name,
    ]);
    final args = (router.current.args! as SituationRouteArgs).args;
    expect(args.caseId, 'case-1');
    expect(args.caseTitle, 'Иванов И. И.');
    expect(args.previousText, 'Пристав не отвечает полгода.');
  });
}
