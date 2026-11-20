import 'dart:async';

import 'package:common_base/di.dart';
import 'package:common_base/localization.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:documents/documents.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:network/network.dart';
import 'package:situation/data/repository/situation_draft_repository_impl.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_navigation.dart';

const _assumption = 'Исходим из того, что должник не работает официально.';

/// Сервер итога хода: `turn-ready` — план, `turn-wait` — план без
/// документов, `turn-v2` — новая версия плана, остальное — стоп. Дело
/// и каталог — по адресу запроса. `POST …/turns` — ход `turn-v2` (D58).
/// Рендер документа (D61): до `PATCH facts` — `missing_fields`, после — `ready`.
/// `POST …/submissions` дописывает подачу в дело (AG-0022).
class _ResultServer extends Fake implements RestClientService {
  final List<Object?> bodies = <Object?>[];
  final List<Object?> patches = <Object?>[];
  final List<Object?> submissions = <Object?>[];

  /// Треки подач дела (AG-0023); пусто — у подач нет сроков.
  final List<Object?> tracks = <Object?>[];
  int turnRequests = 0;

  /// `GET …/plan` отдаёт план `turn-v2` (S10 → S9, AG-0046); иначе — `404`.
  bool hasCurrentPlan = false;

  /// Дело «Окончено», лист потеряли приставы (AG-0048, D84): ход
  /// `turn-closed-lost` со сменой статуса в шаге.
  bool isClosedLost = false;

  /// `PATCH …/facts` — `409 case_archived`: дело завершили на другом
  /// устройстве (D70).
  bool isArchivedOnPatch = false;

  static const _missingField = <String, dynamic>{
    'field': 'debtor_profile.known_property',
    'label': 'Известное имущество должника',
    'hint': null,
    'required': true,
    'kind': 'text',
    'group': null,
    'affects_paragraph': null,
    'transient': false,
  };

  Map<String, dynamic> _document() => <String, dynamic>{
    'id': 'doc-1',
    'case_id': 'case-1',
    'plan_id': null,
    'template_id': 'req_ip_status_info',
    if (patches.isEmpty) ...{
      'status': 'missing_fields',
      'missing_fields': [_missingField],
      'file': null,
    } else ...{
      'status': 'ready',
      'missing_fields': <Object>[],
      'file': {
        'url': 'https://files.test/a.docx?sig=1',
        'expires_at': '2099-01-01T00:00:00Z',
        'file_name': 'Заявление о ходе производства.docx',
      },
    },
  };

  static Map<String, dynamic> _plan(String turnId) =>
      turnId == 'turn-closed-lost'
      ? _closedLostPlan
      : <String, dynamic>{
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
          'assumptions': turnId == 'turn-v2'
              ? <String>[]
              : <String>[_assumption],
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

  /// Мок `closed_lost` (AG-0048): шаг 3 без документа со `switch_status`.
  static const _closedLostPlan = <String, dynamic>{
    'id': 'plan-closed-lost',
    'case_id': 'case-1',
    'turn_id': 'turn-closed-lost',
    'version': 1,
    'stale': false,
    'created_at': '2026-09-19T10:00:09Z',
    'missing_fields': <String, dynamic>{},
    'algorithm': 'base',
    'summary': 'Приставы потеряли исполнительный лист.',
    'assumptions': <String>[],
    'warnings': <Object>[],
    'steps': [
      {
        'n': 1,
        'kind': 'action',
        'phase': 'now',
        'title': 'Получите дубликат листа',
        'body': 'В суде',
        'documents': <String>[],
        'condition': null,
        'deadline': null,
      },
      {
        'n': 2,
        'kind': 'action',
        'phase': 'later',
        'title': 'Подайте заявление о возбуждении производства по дубликату',
        'body': 'Как при статусе «Не возбуждено»',
        'documents': <String>[],
        'condition': null,
        'deadline': null,
        'switch_status': 'not_opened',
      },
    ],
    'documents': <Object>[],
  };

  Map<String, dynamic> _case() => <String, dynamic>{
    'id': 'case-1',
    'title': 'Иванов И. И.',
    'status': 'active',
    'plan_status': 'actual',
    'created_at': '2026-09-01T00:00:00Z',
    'updated_at': '2026-09-19T10:00:09Z',
    'facts': {
      'schema_version': 1,
      'submissions': submissions,
      if (isClosedLost) ...{
        'creditor': {'full_name': 'Иванова Мария Сергеевна'},
        'enforcement': {
          'status': 'closed',
          'closed_at': '2026-05-01',
          'closed_reason': 'impossible',
          'writ_lost': 'bailiffs',
          'region': '77',
        },
        'debt': {'amount': 90000},
      },
    },
    'submission_tracks': tracks,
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
  }) async {
    turnRequests++;

    return RestResponse<T>(
      data: parser!.parse(_turn(url.split('/').last)),
      headers: const {
        'date': ['Sat, 19 Sep 2026 10:00:10 GMT'],
      },
    );
  }

  @override
  Future<T> get<T>(
    String url, {
    Map<String, dynamic>? params,
    Options? options,
    CancelToken? cancelToken,
    DataParser<T>? parser,
  }) =>
      (hasCurrentPlan && url.endsWith('/plan')
          ? Future.value(parser!.parse(_plan('turn-v2')))
          : null) ??
      casesScreensGet(url, parser) ??
      Future.value(
        parser!.parse(switch (url) {
          _ when url.endsWith('/catalog') => _catalog,
          _ when url.endsWith('/events') => _events,
          _ when url.endsWith('/question-bank') => _bank,
          // Версия плана — S8 в архиве (D72): версия 1 — план `turn-ready`.
          _ when url.contains('/plans/') => _plan('turn-ready'),
          _ => _case(),
        }),
      );

  /// Журнал S10 (AG-0033): текущая версия 2 (`turn-v2`), прежняя 1;
  /// подготовленный документ и набор «Скачать все» (AG-0046).
  static const _events = <String, dynamic>{
    'items': [
      {
        'id': 'ev-prepared-one',
        'kind': 'document_prepared',
        'at': '2026-09-21T10:00:00Z',
        'document_prepared': {
          'template_ids': ['req_ip_status_info'],
        },
      },
      {
        'id': 'ev-prepared-all',
        'kind': 'document_prepared',
        'at': '2026-09-21T09:00:00Z',
        'document_prepared': {
          'template_ids': ['req_ip_status_info', 'complaint_osp_head'],
        },
      },
      {
        'id': 'ev-plan-2',
        'kind': 'plan_version',
        'at': '2026-09-20T10:00:00Z',
        'plan_version': {
          'version': 2,
          'turn_id': 'turn-v2',
          'steps_count': 1,
          'documents_count': 1,
          'is_current': true,
        },
      },
      {
        'id': 'ev-plan-1',
        'kind': 'plan_version',
        'at': '2026-09-19T10:00:09Z',
        'plan_version': {
          'version': 1,
          'turn_id': 'turn-ready',
          'steps_count': 2,
          'documents_count': 1,
          'is_current': false,
        },
      },
      {
        'id': 'ev-created',
        'kind': 'case_created',
        'at': '2026-09-01T00:00:00Z',
      },
    ],
    'next_cursor': null,
  };

  static const _bank = <String, dynamic>{
    'version': 'v1',
    'questions': <Object>[],
  };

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
    if (url.contains('/documents/')) return parser!.parse(_document());
    if (url.endsWith('/submissions')) {
      submissions.add(body);

      return parser!.parse(_case());
    }
    bodies.add(body);

    return parser!.parse(<String, dynamic>{
      'turn_id': 'turn-v2',
      'status': 'processing',
    });
  }

  @override
  Future<T> patch<T>(
    String url, {
    Object? body,
    Map<String, dynamic>? params,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    DataParser<T>? parser,
  }) async {
    patches.add(body);
    if (isArchivedOnPatch) {
      throw const ServerFailure<ServerError>(
        statusCode: 409,
        model: ServerError(code: 'case_archived', message: 'Case archived'),
      );
    }

    return parser!.parse(_case());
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

    expect(stackOf(router), <String?>[CasesRoute.name, PlanRoute.name]);
    expect((router.current.args! as PlanRouteArgs).turnId, 'turn-ready');
    expect(find.text('Пристав бездействует'), findsOneWidget);
    expect(find.text('Заявление о ходе производства'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(stackOf(router), <String?>[CasesRoute.name, CaseHubRoute.name]);
  });

  testWidgets('S8 → S9 → «Сформировать» → назад: план перечитан (D61)', (
    tester,
  ) async {
    final router = await pumpPlan(tester, 'turn-ready');

    await tester.ensureVisible(find.text('Заявление о ходе производства'));

    await tester.tap(find.text('Заявление о ходе производства'));
    await frames(tester);

    expect(stackOf(router), <String?>[
      CasesRoute.name,
      PlanRoute.name,
      DocumentRoute.name,
    ]);
    expect(find.text('Шаг 1 · Подайте запрос'), findsOneWidget);
    expect(find.text('НУЖНЫ ДАННЫЕ · 1 ПОЛЕ'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Автомобиль');
    await tester.pump();
    await tester.tap(find.text('Сформировать документ'));
    await frames(tester);

    expect(server.patches, [
      {
        'debtor_profile': {'known_property': 'Автомобиль'},
      },
    ]);
    expect(find.text('ГОТОВ К ПОДАЧЕ'), findsOneWidget);

    final turnRequests = server.turnRequests;
    await tester.binding.handlePopRoute();
    await frames(tester);

    expect(stackOf(router), <String?>[CasesRoute.name, PlanRoute.name]);
    expect(server.turnRequests, turnRequests + 1);
    expect(find.text('Пристав бездействует.'), findsOneWidget);
  });

  testWidgets(
    'S9 → «Отметить» → форма → S9-submitted → S8 с ПОДАНО (AG-0022)',
    (tester) async {
      final router = await pumpPlan(tester, 'turn-ready');
      await tester.ensureVisible(find.text('Заявление о ходе производства'));
      await tester.tap(find.text('Заявление о ходе производства'));
      await frames(tester);
      await tester.enterText(find.byType(TextField), 'Автомобиль');
      await tester.pump();
      await tester.tap(find.text('Сформировать документ'));
      await frames(tester);

      await tester.tap(find.text('Отметить'));
      await frames(tester);

      expect(stackOf(router), <String?>[
        CasesRoute.name,
        PlanRoute.name,
        DocumentRoute.name,
        SubmissionFormRoute.name,
      ]);
      expect(find.text('Отметить подачу'), findsOneWidget);
      expect(find.text('Из плана · шаг 1'), findsOneWidget);

      await tester.tap(find.text('Сохранить подачу'));
      await frames(tester);

      expect(stackOf(router), <String?>[
        CasesRoute.name,
        PlanRoute.name,
        DocumentRoute.name,
      ]);
      expect(server.submissions, hasLength(1));
      expect(
        (server.submissions.single! as Map<String, dynamic>)['template_id'],
        'req_ip_status_info',
      );
      expect(find.textContaining('ПОДАНО'), findsOneWidget);
      expect(find.text('Отметить ещё раз'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await frames(tester);

      expect(stackOf(router), <String?>[CasesRoute.name, PlanRoute.name]);
      expect(find.text('ПОДАНО'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 4));
    },
  );

  testWidgets('S9 без изменений — назад на S8 без перечитывания', (
    tester,
  ) async {
    final router = await pumpPlan(tester, 'turn-ready');

    await tester.ensureVisible(find.text('Заявление о ходе производства'));

    await tester.tap(find.text('Заявление о ходе производства'));
    await frames(tester);
    final turnRequests = server.turnRequests;

    await tester.binding.handlePopRoute();
    await frames(tester);

    expect(stackOf(router), <String?>[CasesRoute.name, PlanRoute.name]);
    expect(server.turnRequests, turnRequests);
  });

  group('S5 поверх S8 (D58, D72)', () {
    for (final (name, turnId, button) in <(String, String, String)>[
      ('S8 · «Ситуация изменилась»', 'turn-ready', 'Ситуация изменилась'),
      ('S8-wait · «Ситуация изменилась»', 'turn-wait', 'Ситуация изменилась'),
      ('S8-stop · «Изменить ответ»', 'turn-stop', 'Изменить ответ'),
    ]) {
      testWidgets('$name — поле пустое, «назад» — на ту же S8', (tester) async {
        final router = await pumpPlan(tester, turnId);

        await tester.tap(find.text(button));
        await tester.pumpAndSettle();

        expect(stackOf(router), <String?>[
          CasesRoute.name,
          PlanRoute.name,
          SituationRoute.name,
        ]);
        final args = (router.current.args! as SituationRouteArgs).args;
        expect(args.caseId, 'case-1');
        expect(args.caseTitle, 'Иванов И. И.');
        expect(args.disputedAssumption, isNull);
        expect(fieldText(tester), isEmpty);
        expect(find.text('Дело · Иванов И. И.'), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(stackOf(router), <String?>[CasesRoute.name, PlanRoute.name]);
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
      const message = 'Неверно: $_assumption';
      expect(fieldText(tester), message);

      await tester.tap(find.text('Разобрать ситуацию'));
      await frames(tester);
      await frames(tester);

      expect(server.bodies.single, const {'message': message});
      expect(stackOf(router), <String?>[CasesRoute.name, PlanRoute.name]);
      expect((router.current.args! as PlanRouteArgs).turnId, 'turn-v2');
      expect(
        find.text('Должник работает — обращаем взыскание на зарплату.'),
        findsOneWidget,
      );
      expect(find.text('Иванов И. И. · план от 20 сентября'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[CasesRoute.name, CaseHubRoute.name]);
    });
  });

  group('«Мои подачи» (AG-0023)', () {
    void seedSubmission() {
      server.submissions.add(<String, dynamic>{
        'id': 'sub-1',
        'template_id': 'req_ip_status_info',
        'submitted_at': '2026-09-18',
        'channel': 'in_person',
        'delivered_at': '2026-09-18',
        'response': 'none',
      });
      server.tracks.add(<String, dynamic>{
        'submission_id': 'sub-1',
        'state': 'waiting',
        'deadline_kind': 'working_days',
        'deadline_from': 'delivery',
        'deadline_total': 16,
        'elapsed': 14,
        'due_at': '2026-10-12',
        'exit_template_id': null,
        'exit_in_plan': false,
      });
    }

    testWidgets('S8 → строка → «Мои подачи» → правка → назад до S8', (
      tester,
    ) async {
      seedSubmission();
      final router = await pumpPlan(tester, 'turn-ready');

      expect(find.text('1 ждёт ответа · ближайший 12 октября'), findsOneWidget);
      // Строка — внизу S8, под шагами (D73).
      await tester.ensureVisible(find.text('Мои подачи'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Мои подачи'));
      await frames(tester);

      expect(stackOf(router), <String?>[
        CasesRoute.name,
        PlanRoute.name,
        MySubmissionsRoute.name,
      ]);
      final args = router.current.args! as MySubmissionsRouteArgs;
      expect(args.turnId, 'turn-ready');
      expect(args.caseTitle, 'Иванов И. И.');
      expect(find.text('Активные 1'), findsOneWidget);

      await tester.ensureVisible(find.text('Заявление о ходе производства'));

      await tester.tap(find.text('Заявление о ходе производства'));
      await frames(tester);

      expect(router.current.name, SubmissionFormRoute.name);
      expect(find.text('Подача'), findsOneWidget);
      expect(find.text('Удалить подачу'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await frames(tester);
      expect(router.current.name, MySubmissionsRoute.name);

      final turnRequests = server.turnRequests;
      await tester.binding.handlePopRoute();
      await frames(tester);

      expect(stackOf(router), <String?>[CasesRoute.name, PlanRoute.name]);
      // Ничего не меняли — план не перечитан.
      expect(server.turnRequests, turnRequests);
    });

    testWidgets('«Отметить подачу» — каталог S4.5a поверх «Мои подачи»', (
      tester,
    ) async {
      seedSubmission();
      final router = await pumpPlan(tester, 'turn-ready');
      // Строка — внизу S8, под шагами (D73).
      await tester.ensureVisible(find.text('Мои подачи'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Мои подачи'));
      await frames(tester);

      await tester.tap(find.text('Отметить подачу'));
      await frames(tester);

      expect(router.current.name, SubmissionDocumentPickerRoute.name);
      expect(
        (router.current.args! as SubmissionDocumentPickerRouteArgs).caseId,
        'case-1',
      );
    });

    testWidgets('подач нет — строки на S8 нет', (tester) async {
      await pumpPlan(tester, 'turn-ready');

      expect(find.text('Мои подачи'), findsNothing);
    });
  });

  group('S10 и S8 в архиве (AG-0033, D72, D79)', () {
    Future<AppRouter> pumpHistory(WidgetTester tester) async {
      final router = await pumpToCases(tester);
      unawaited(
        router.push(
          CaseHistoryRoute(caseId: 'case-1', caseTitle: 'Иванов И. И.'),
        ),
      );
      await tester.pumpAndSettle();

      return router;
    }

    testWidgets('прежняя версия → S8 в архиве, «назад» — в журнал', (
      tester,
    ) async {
      final router = await pumpHistory(tester);

      expect(stackOf(router), <String?>[
        CasesRoute.name,
        CaseHistoryRoute.name,
      ]);
      await tester.tap(find.text('План составлен'));
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[
        CasesRoute.name,
        CaseHistoryRoute.name,
        PlanArchiveRoute.name,
      ]);
      expect(find.text('Прежний план'), findsOneWidget);
      expect(find.text('19 сентября · архив'), findsOneWidget);
      expect(find.text('Ситуация изменилась'), findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[
        CasesRoute.name,
        CaseHistoryRoute.name,
      ]);
    });

    testWidgets('«К текущему плану» — текущая S8 вместо архивной', (
      tester,
    ) async {
      final router = await pumpHistory(tester);
      await tester.tap(find.text('План составлен'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('К текущему плану'));
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[
        CasesRoute.name,
        CaseHistoryRoute.name,
        PlanRoute.name,
      ]);
      expect((router.current.args! as PlanRouteArgs).turnId, 'turn-v2');
      // «Назад» с текущей S8 — в журнал, а не на S3 (ревью AG-0033).
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[
        CasesRoute.name,
        CaseHistoryRoute.name,
      ]);
    });

    testWidgets('текущая версия — S8 по её ходу поверх журнала', (
      tester,
    ) async {
      final router = await pumpHistory(tester);

      await tester.tap(find.text('План обновлён'));
      await tester.pumpAndSettle();

      expect(stackOf(router).last, PlanRoute.name);
      expect((router.current.args! as PlanRouteArgs).turnId, 'turn-v2');
      await tester.tap(find.bySemanticsLabel('Назад').last);
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[
        CasesRoute.name,
        CaseHistoryRoute.name,
      ]);
    });
    testWidgets('документ в шаге плана → S9 «в плане» поверх журнала', (
      tester,
    ) async {
      server.hasCurrentPlan = true;
      final router = await pumpHistory(tester);

      await tester.tap(
        find.text('Подготовлен документ «Заявление о ходе производства»'),
      );
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[
        CasesRoute.name,
        CaseHistoryRoute.name,
        DocumentRoute.name,
      ]);
      final args = router.current.args! as DocumentRouteArgs;
      expect(args.templateId, 'req_ip_status_info');
      expect(args.stepNumber, 1);
      expect(args.stepTitle, 'Подайте запрос');
      expect(args.planCreatedAt, DateTime.utc(2026, 9, 20, 10, 0, 9));
      expect(args.turnId, 'turn-v2');
      expect(args.entry, DocumentEntry.plan);
    });

    testWidgets('плана нет — S9 «из каталога» с ходом из журнала', (
      tester,
    ) async {
      final router = await pumpHistory(tester);

      await tester.tap(
        find.text('Подготовлен документ «Заявление о ходе производства»'),
      );
      await tester.pumpAndSettle();

      expect(stackOf(router).last, DocumentRoute.name);
      final args = router.current.args! as DocumentRouteArgs;
      expect(args.entry, DocumentEntry.catalog);
      expect(args.stepNumber, isNull);
      expect(args.turnId, 'turn-v2');
    });

    testWidgets('набор документов → текущая S8 поверх журнала', (tester) async {
      final router = await pumpHistory(tester);

      await tester.tap(find.text('Подготовлены документы (2 шт.)'));
      await tester.pumpAndSettle();

      expect(stackOf(router), <String?>[
        CasesRoute.name,
        CaseHistoryRoute.name,
        PlanRoute.name,
      ]);
      expect((router.current.args! as PlanRouteArgs).turnId, 'turn-v2');
    });
  });

  group('смена статуса с S8 (AG-0048, D84)', () {
    testWidgets(
      '«Изменить статус…» → «Сменить» → анкета дела → один патч → S5 по делу',
      (tester) async {
        server.isClosedLost = true;
        final router = await pumpPlan(tester, 'turn-closed-lost');

        final action = find.text('Изменить статус на «Не возбуждено»');
        await tester.ensureVisible(action);
        await tester.tap(action);
        await tester.pumpAndSettle();
        expect(find.text('Сменить статус производства?'), findsOneWidget);

        await tester.tap(find.text('Сменить'));
        await tester.pumpAndSettle();

        expect(stackOf(router).last, IntakeFlowRoute.name);
        expect(find.text('Анкета · шаг 1 из 4'), findsOneWidget);
        expect(
          find.text('Вы уже направляли исполнительный лист в ОСП?'),
          findsOneWidget,
        );
        // До конца анкеты на сервер ничего не уходит.
        expect(server.patches, isEmpty);

        await tester.tap(find.text('Да, направлял(а)'));
        await tester.tap(find.text('Дальше'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Лично через канцелярию (под штамп)'));
        await tester.enterText(find.byType(EditableText).first, '14.09.2026');
        await tester.tap(find.text('К описанию ситуации'));
        await tester.pumpAndSettle();

        expect(server.patches, hasLength(1));
        final patch = server.patches.single! as Map<String, Object?>;
        final enforcement = patch['enforcement']! as Map<String, Object?>;
        expect(enforcement['status'], 'not_opened');
        expect(enforcement['writ_sent'], isTrue);
        expect(enforcement['writ_lost'], isNull);
        expect(patch.containsKey('debt'), isFalse);
        expect(patch.containsKey('creditor'), isFalse);

        expect(stackOf(router).last, SituationRoute.name);
        final args = (router.current.args! as SituationRouteArgs).args;
        expect(args.caseId, 'case-1');
        expect(args.caseTitle, 'Иванов И. И.');
      },
    );

    testWidgets(
      'патч правки — 409 case_archived: тост, анкета закрыта с последнего шага, S8 сверху',
      (tester) async {
        server
          ..isClosedLost = true
          ..isArchivedOnPatch = true;
        final router = await pumpPlan(tester, 'turn-closed-lost');

        final action = find.text('Изменить статус на «Не возбуждено»');
        await tester.ensureVisible(action);
        await tester.tap(action);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Сменить'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Да, направлял(а)'));
        await tester.tap(find.text('Дальше'));
        await tester.pumpAndSettle();
        expect(find.text('Анкета · шаг 2 из 2'), findsOneWidget);
        await tester.tap(find.text('Лично через канцелярию (под штамп)'));
        await tester.enterText(find.byType(EditableText).first, '14.09.2026');
        await tester.tap(find.text('К описанию ситуации'));
        await tester.pump();
        await tester.pump();

        expect(server.patches, hasLength(1));
        expect(
          find.text(
            'Дело завершили на другом устройстве — изменения не сохранились',
          ),
          findsOneWidget,
        );
        await tester.pumpAndSettle();

        // Анкета ушла целиком, а не на шаг назад (`PopScope(canPop: false)`
        // на последнем шаге, ревью AG-0048).
        expect(stackOf(router).last, PlanRoute.name);
        expect(stackOf(router), isNot(contains(IntakeFlowRoute.name)));
        expect(find.text('Анкета · шаг 1 из 2'), findsNothing);
        expect(server.patches, hasLength(1));
        await tester.pumpAndSettle(const Duration(seconds: 5));
      },
    );

    testWidgets('«Назад» с шага 1 правки — S8, патча нет', (tester) async {
      server.isClosedLost = true;
      final router = await pumpPlan(tester, 'turn-closed-lost');

      final action = find.text('Изменить статус на «Не возбуждено»');
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Сменить'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(AlgIcons.arrowBack).last);
      await tester.pumpAndSettle();

      expect(stackOf(router).last, PlanRoute.name);
      expect(server.patches, isEmpty);
    });
  });
}
